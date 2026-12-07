import Foundation
import XCTest
@testable import EMSCore
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Attrappe des EMS: antwortet je Pfad mit vorbereiteten Antworten und merkt sich die Requests.
final class FakeTransport: HTTPTransport, @unchecked Sendable {
    struct Reply {
        let status: Int
        let body: String
    }

    private let lock = NSLock()
    private var handlers: [(URLRequest) -> Reply?] = []
    private(set) var requests: [URLRequest] = []
    var delay: UInt64 = 0

    func on(_ handler: @escaping (URLRequest) -> Reply?) { lock.withLock { handlers.append(handler) } }

    var paths: [String] { lock.withLock { requests.map { $0.url!.path } } }

    func count(_ path: String) -> Int { paths.filter { $0 == path }.count }

    func perform(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        if delay > 0 { try await Task.sleep(nanoseconds: delay) }
        let reply: Reply = lock.withLock {
            requests.append(request)
            for h in handlers.reversed() { if let r = h(request) { return r } }
            return Reply(status: 404, body: #"{"detail":"Not Found"}"#)
        }
        let response = HTTPURLResponse(url: request.url!, statusCode: reply.status, httpVersion: nil, headerFields: nil)!
        return (Data(reply.body.utf8), response)
    }
}

private func bodyJSON(_ r: URLRequest) -> JSONObject { r.httpBody.flatMap { JSONValue.parse($0)?.objectValue } ?? [:] }

final class EmsApiTests: XCTestCase {
    private func token(_ access: String, refresh: String? = "r1", expires: Int = 1800) -> String {
        var o: JSONObject = ["access_token": .string(access), "expires_in": .number(Double(expires)), "username": "jan", "role": "admin"]
        if let refresh { o["refresh_token"] = .string(refresh) }
        return JSONValue.object(o).jsonText
    }

    func testLoginStoresRefreshTokenNotPassword() async throws {
        let t = FakeTransport()
        t.on { $0.url!.path == "/ems/api/v1/auth/app-login" ? .init(status: 200, body: self.token("a1")) : nil }
        let store = InMemorySessionStore()
        let api = EmsApi(store: store, transport: t)
        let tok = try await api.login(server: "https://ems.example.de/ems/", username: " jan ", password: "geheim", deviceName: "iPhone")
        XCTAssertEqual("a1", tok.accessToken)
        XCTAssertEqual("https://ems.example.de/ems", store.serverUrl)
        XCTAssertEqual("r1", store.refreshToken)
        XCTAssertEqual("admin", store.role)
        XCTAssertTrue(api.isAdmin)
        let sent = bodyJSON(t.requests[0])
        XCTAssertEqual("jan", sent["username"])
        XCTAssertEqual("iPhone", sent["device_name"])
        XCTAssertNil(sent["otp"])
    }

    func testLoginWithTwoFactorAsksForCode() async throws {
        let t = FakeTransport()
        t.on { r in
            guard r.url!.path == "/api/v1/auth/app-login" else { return nil }
            return bodyJSON(r)["otp"] == "123456"
                ? .init(status: 200, body: self.token("a1"))
                : .init(status: 401, body: #"{"detail":"Bestätigungscode eingeben","otp_required":true}"#)
        }
        let api = EmsApi(store: InMemorySessionStore(), transport: t)
        do {
            try await api.login(server: "192.168.1.20:8090", username: "jan", password: "pw", deviceName: "iPhone")
            XCTFail("Code erwartet")
        } catch let e as OtpRequiredError {
            XCTAssertEqual("Bestätigungscode eingeben", e.message)
        }
        try await api.login(server: "192.168.1.20:8090", username: "jan", password: "pw", deviceName: "iPhone", otp: " 123456 ")
        XCTAssertEqual("http://192.168.1.20:8090/api/v1/auth/app-login", t.requests.last?.url?.absoluteString)
    }

    func testWrongPasswordIsPlainError() async {
        let t = FakeTransport()
        t.on { _ in .init(status: 401, body: #"{"detail":"Benutzername oder Passwort falsch"}"#) }
        let api = EmsApi(store: InMemorySessionStore(), transport: t)
        do {
            try await api.login(server: "ems.local", username: "jan", password: "x", deviceName: "iPhone")
            XCTFail()
        } catch let e as ApiException {
            XCTAssertEqual(401, e.code)
            XCTAssertEqual("Benutzername oder Passwort falsch", e.message)
        } catch {
            XCTFail("\(error)")
        }
    }

    func testOldServerWithoutRefreshTokenIsRejected() async {
        let t = FakeTransport()
        t.on { _ in .init(status: 200, body: self.token("a1", refresh: nil)) }
        let store = InMemorySessionStore()
        let api = EmsApi(store: store, transport: t)
        do {
            try await api.login(server: "ems.local", username: "jan", password: "x", deviceName: "iPhone")
            XCTFail()
        } catch let e as ApiException {
            XCTAssertTrue(e.message.contains("EMS aktualisieren"))
            XCTAssertNil(store.refreshToken)
        } catch {
            XCTFail("\(error)")
        }
    }

    func testRefreshesOnStartAndRetriesOnceAfter401() async throws {
        let t = FakeTransport()
        var issued = 0
        t.on { r in
            guard r.url!.path == "/api/v1/auth/refresh" else { return nil }
            XCTAssertEqual("r1", bodyJSON(r)["refresh_token"])
            issued += 1
            return .init(status: 200, body: self.token("a\(issued)"))
        }
        t.on { r in
            guard r.url!.path == "/api/v1/energyflow/status" else { return nil }
            // a1 wird vom Server abgelehnt (z. B. Server-Neustart), a2 gilt
            return r.value(forHTTPHeaderField: "Authorization") == "Bearer a2"
                ? .init(status: 200, body: #"{"pv_production_w":3000,"unknown_field":1}"#)
                : .init(status: 401, body: #"{"detail":"Token abgelaufen"}"#)
        }
        let store = InMemorySessionStore(serverUrl: "http://ems.local", username: "jan", role: "user", refreshToken: "r1")
        let api = EmsApi(store: store, transport: t)
        let flow: EnergyFlow = try await api.get("/api/v1/energyflow/status")
        XCTAssertEqual(3000, flow.pvProductionW)
        XCTAssertEqual(["/api/v1/auth/refresh", "/api/v1/energyflow/status", "/api/v1/auth/refresh", "/api/v1/energyflow/status"], t.paths)
        XCTAssertEqual("application/json", t.requests[1].value(forHTTPHeaderField: "Accept"))
        // danach kein weiterer Refresh, solange der Token gilt
        _ = try await api.get("/api/v1/energyflow/status", as: EnergyFlow.self)
        XCTAssertEqual(2, t.count("/api/v1/auth/refresh"))
    }

    func testExpiredAccessTokenIsRenewedBeforeRequest() async throws {
        let t = FakeTransport()
        var n = 0
        t.on { r in
            guard r.url!.path == "/api/v1/auth/refresh" else { return nil }
            n += 1
            return .init(status: 200, body: self.token("a\(n)", expires: 120))
        }
        t.on { $0.url!.path == "/api/v1/me" ? .init(status: 200, body: #"{"id":"u1","username":"jan","role":"user"}"#) : nil }
        let now = LockedDate(Date(timeIntervalSince1970: 1_800_000_000))
        let api = EmsApi(store: InMemorySessionStore(serverUrl: "http://ems.local", refreshToken: "r1"), transport: t,
                         clock: { now.value })
        _ = try await api.get("/api/v1/me", as: Me.self)
        now.value = now.value.addingTimeInterval(59) // 120 s - 60 s Puffer
        _ = try await api.get("/api/v1/me", as: Me.self)
        XCTAssertEqual(1, t.count("/api/v1/auth/refresh"))
        now.value = now.value.addingTimeInterval(2)
        _ = try await api.get("/api/v1/me", as: Me.self)
        XCTAssertEqual(2, t.count("/api/v1/auth/refresh"))
    }

    func testParallelRequestsShareOneRefresh() async throws {
        let t = FakeTransport()
        t.delay = 20_000_000
        t.on { $0.url!.path == "/api/v1/auth/refresh" ? .init(status: 200, body: self.token("a1")) : nil }
        t.on { $0.url!.path == "/api/v1/me" ? .init(status: 200, body: #"{"id":"u1","username":"jan","role":"user"}"#) : nil }
        let api = EmsApi(store: InMemorySessionStore(serverUrl: "http://ems.local", refreshToken: "r1"), transport: t)
        try await withThrowingTaskGroup(of: Me.self) { group in
            for _ in 0..<5 { group.addTask { try await api.get("/api/v1/me") } }
            for try await me in group { XCTAssertEqual("jan", me.username) }
        }
        XCTAssertEqual(1, t.count("/api/v1/auth/refresh"))
        XCTAssertEqual(5, t.count("/api/v1/me"))
    }

    func testRevokedRefreshTokenLogsOut() async {
        let t = FakeTransport()
        t.on { $0.url!.path == "/api/v1/auth/refresh" ? .init(status: 401, body: #"{"detail":"abgemeldet"}"#) : nil }
        let store = InMemorySessionStore(serverUrl: "http://ems.local", username: "jan", role: "admin", refreshToken: "r1")
        let loggedOut = expectation(description: "abgemeldet")
        let api = EmsApi(store: store, transport: t, onLoggedOut: { loggedOut.fulfill() })
        do {
            _ = try await api.get("/api/v1/me", as: Me.self)
            XCTFail()
        } catch {
            XCTAssertTrue(error is AuthExpiredError)
        }
        await fulfillment(of: [loggedOut], timeout: 1)
        XCTAssertNil(store.refreshToken)
        XCTAssertNil(store.role)
        XCTAssertEqual("http://ems.local", store.serverUrl) // Adresse bleibt fürs nächste Anmelden
        XCTAssertFalse(api.isLoggedIn)
    }

    func testErrorsCarryServerDetail() async throws {
        let t = FakeTransport()
        t.on { $0.url!.path == "/api/v1/auth/refresh" ? .init(status: 200, body: self.token("a1")) : nil }
        t.on { $0.url!.path == "/api/v1/charging" ? .init(status: 403, body: "") : nil }
        t.on { $0.url!.path == "/api/v1/vehicles/authorize" && $0.httpMethod == "POST"
            ? .init(status: 409, body: #"{"detail":{"message":"Mehrere","wallboxes":[{"id":"wb1","name":"Garage"},{"id":"wb2","name":"Carport"}]}}"#) : nil }
        t.on { $0.url!.path == "/api/v1/vehicles/authorize/Garage 1" && $0.httpMethod == "DELETE"
            ? .init(status: 404, body: #"{"detail":"Keine wartende Freigabe"}"#) : nil }
        let api = EmsApi(store: InMemorySessionStore(serverUrl: "http://ems.local", refreshToken: "r1"), transport: t)
        do {
            _ = try await api.get("/api/v1/charging", as: ChargingOverview.self)
            XCTFail()
        } catch let e as ApiException {
            XCTAssertEqual("Keine Berechtigung (Admin-Rechte nötig)", e.message)
        }
        let outcome = try await api.releaseVehicle(AuthorizeRequest(tagUid: "04A22B1A"))
        guard case .chooseWallbox(let options) = outcome else { return XCTFail("\(outcome)") }
        XCTAssertEqual(2, options.count)
        let sent = bodyJSON(t.requests.first { $0.url!.path == "/api/v1/vehicles/authorize" }!)
        XCTAssertEqual("04A22B1A", sent["tag_uid"])
        XCTAssertEqual(false, sent["move"])
        XCTAssertNil(sent["vehicle_id"]) // nil wird nicht gesendet
        let cancel = await api.cancelRelease(wallboxId: "Garage 1")
        XCTAssertTrue(cancel.message.contains("schon gesetzt"))
        XCTAssertTrue(t.requests.last!.url!.absoluteString.hasSuffix("/authorize/Garage%201"))
    }

    func testUnreachableServerHasCodeZero() async {
        struct Down: HTTPTransport {
            func perform(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) { throw URLError(.cannotConnectToHost) }
        }
        let api = EmsApi(store: InMemorySessionStore(), transport: Down())
        do {
            try await api.login(server: "192.168.1.20:8090", username: "a", password: "b", deviceName: "c")
            XCTFail()
        } catch let e as ApiException {
            XCTAssertEqual(0, e.code)
            XCTAssertTrue(e.message.hasPrefix("EMS nicht erreichbar"))
        } catch {
            XCTFail("\(error)")
        }
    }

    func testLogoutForgetsSessionEvenIfServerFails() async throws {
        let t = FakeTransport()
        t.on { $0.url!.path == "/api/v1/auth/app-logout" ? .init(status: 500, body: "") : nil }
        let store = InMemorySessionStore(serverUrl: "http://ems.local", refreshToken: "r1")
        let api = EmsApi(store: store, transport: t)
        await api.logout()
        XCTAssertNil(store.refreshToken)
        XCTAssertEqual(["/api/v1/auth/app-logout"], t.paths)
        XCTAssertEqual("r1", bodyJSON(t.requests[0])["refresh_token"])
    }

    func testModelDefaultsAndNullCoercion() throws {
        // fehlende Felder -> Standard, null bei Nicht-Optional -> Standard, unbekannte Felder ignoriert
        let p = try decode(ChargePoint.self, #"{"wallbox_id":"wb1","name":"Garage","priority":null,"neu":{"x":1},"status":{"charging":null}}"#)
        XCTAssertEqual(100, p.priority)
        XCTAssertEqual("manual", p.config.mode)
        XCTAssertFalse(p.status.charging)
        XCTAssertNil(p.vehicle)
        let lm = try decode(LoadManagementStatus.self, #"{"active":true,"devices":{"wb1":{"type":"wallbox","allowed_amps":0}}}"#)
        XCTAssertEqual("wallbox", lm.devices["wb1"]?.str("type"))
        let summary = try decode(EnergySummary.self, #"{"has_data":true,"totals":{"pv_kwh":12.5,"grid_kwh":null},"kpi":{"autarky":0.8}}"#)
        XCTAssertEqual(12.5, summary.totals["pv_kwh"]!)
        XCTAssertEqual(0.8, summary.kpi.num("autarky"))
    }
}

/// Uhr für Tests, die sich verstellen lässt.
final class LockedDate: @unchecked Sendable {
    private let lock = NSLock()
    private var _value: Date
    init(_ v: Date) { _value = v }
    var value: Date {
        get { lock.withLock { _value } }
        set { lock.withLock { _value = newValue } }
    }
}
