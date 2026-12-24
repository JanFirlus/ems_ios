import Foundation
import XCTest
@testable import EMSCore

final class MemoryWatchStorage: WatchStorage, @unchecked Sendable {
    private let lock = NSLock()
    private var values: [String: Data] = [:]
    func read(_ key: String) -> Data? { lock.withLock { values[key] } }
    func write(_ key: String, _ value: Data?) -> Bool {
        lock.withLock { values[key] = value }
        return true
    }
}

final class WatchTests: XCTestCase {
    private let utc = TimeZone(identifier: "UTC")!
    private let login = WatchLogin(server: "http://ems.local", username: "anna", role: "user", refreshToken: "r1", sessionId: "s1")

    // MARK: Texte

    func testEnergyLinesAndChargingCar() {
        let s = WatchSnapshot(
            energy: WatchEnergy(pvW: 3200, houseW: 850, gridW: -1500, batteryW: 800, batterySoc: 62),
            vehicles: [WatchVehicle(id: "1", name: "Zoe", soc: 40),
                       WatchVehicle(id: "2", name: "ID.4", soc: 55, charging: true, powerW: 11000)])
        XCTAssertEqual(["PV 3,2 kW", "Haus 850 W", "Einspeisung 1,5 kW", "Akku 62 % · lädt 800 W"],
                       WatchLines.energy(s.energy!).map { "\($0.label) \($0.value)" })
        XCTAssertEqual("55 % · 11,0 kW", WatchLines.chargingCar(s)?.value)
        XCTAssertEqual(["Haus"], WatchLines.energy(WatchEnergy(houseW: 300)).map(\.label))
        XCTAssertNil(WatchLines.chargingCar(WatchSnapshot()))
        XCTAssertEqual("lädt", WatchLines.chargingCar(WatchSnapshot(vehicles: [WatchVehicle(id: "1", name: "Zoe", charging: true)]))?.value)
    }

    func testStatus() {
        let at = instant("2026-12-24T12:05:00Z")
        func text(_ s: WatchSnapshot, after: TimeInterval = 60) -> String {
            WatchLines.status(s, now: at.addingTimeInterval(after), zone: utc)
        }
        XCTAssertTrue(text(WatchSnapshot(loggedIn: false)).contains("Apple Watch"))
        XCTAssertEqual("Wird geladen …", text(WatchSnapshot()))
        XCTAssertEqual("Stand 12:05", text(WatchSnapshot(updatedAt: at)))
        XCTAssertEqual("Stand 12:05 · veraltet", text(WatchSnapshot(updatedAt: at), after: 3600))
        XCTAssertEqual("Stand 24.12. 12:05 · veraltet", text(WatchSnapshot(updatedAt: at), after: 86400))
        XCTAssertEqual("Stand 12:05 · keine Verbindung", text(WatchSnapshot(updatedAt: at, error: "keine Verbindung")))
        XCTAssertEqual("Stand 12:05 · Messwerte alt", text(WatchSnapshot(updatedAt: at, energy: WatchEnergy(stale: true))))
    }

    func testVehicleAction() {
        var v = WatchVehicle(id: "1", name: "Zoe", chargePoint: "Garage", chargePointId: "wb")
        XCTAssertNil(v.action)
        v.connected = true
        XCTAssertEqual(.pause, v.action)
        XCTAssertEqual("steckt an Garage", v.detail)
        v.canStart = true
        XCTAssertEqual(.start, v.action)
        v.charging = true
        v.powerW = 11000
        XCTAssertEqual(.pause, v.action)
        XCTAssertEqual("lädt 11,0 kW · Garage", v.detail)
        v.charging = false
        v.paused = true
        XCTAssertEqual(.resume, v.action)
        XCTAssertEqual("gestoppt an Garage", v.detail)
    }

    // MARK: Abruf

    private func server(_ replies: [String: String]) -> FakeTransport {
        let t = FakeTransport()
        t.on { replies[$0.url!.path].map { .init(status: 200, body: $0) } }
        t.on { $0.url!.path == "/api/v1/auth/refresh" ? .init(status: 200, body: #"{"access_token":"a","expires_in":1800,"role":"user"}"#) : nil }
        return t
    }

    private func api(_ t: HTTPTransport) -> EmsApi {
        EmsApi(store: InMemorySessionStore(serverUrl: "http://ems.local", username: "anna", role: "user", refreshToken: "r0"), transport: t)
    }

    func testSnapshot() async {
        let t = server([
            "/api/v1/energyflow/status": #"{"pv_production_w":3200,"grid_import_w":0,"grid_export_w":1500}"#,
            "/api/v1/vehicles/summary": #"{"vehicles":[{"id":"1","name":"Zoe","enabled":true,"soc_percent":55,"soc_estimated":true,"charge_point_id":"wb1","charge_point_name":"Garage","charging":true,"power_w":11000},{"id":"2","name":"Alt","enabled":false}]}"#,
            "/api/v1/charging": #"{"points":[{"wallbox_id":"wb1","name":"Garage","status":{"vehicle_connected":true}}]}"#,
            "/api/v1/vehicles": #"[{"id":"1","name":"Zoe","api_provider":"myskoda","live":{"soc_percent":55}}]"#,
        ])
        let s = await api(t).watchSnapshot(old: WatchSnapshot())
        XCTAssertNil(s.error)
        XCTAssertNotNil(s.updatedAt)
        XCTAssertEqual(-1500, s.energy?.gridW)
        XCTAssertEqual([WatchVehicle(id: "1", name: "Zoe", soc: 55, socEstimated: true, charging: true, powerW: 11000,
                                     chargePoint: "Garage", chargePointId: "wb1", connected: true, canStart: true)], s.vehicles)
        XCTAssertEqual("Zoe · ~55 %", s.vehicles?.first?.title)
    }

    func testSnapshotFromOlderEmsKeepsOldEnergyOnError() async {
        let t = server(["/api/v1/vehicles": #"[{"id":"1","name":"Zoe","soc_percent":40,"live":null}]"#])
        t.on { $0.url!.path == "/api/v1/energyflow/status" ? .init(status: 502, body: "") : nil }
        let s = await api(t).watchSnapshot(old: WatchSnapshot(energy: WatchEnergy(pvW: 1), demo: true))
        XCTAssertEqual("EMS-Fehler 502", s.error)
        XCTAssertEqual(1, s.energy?.pvW)
        XCTAssertEqual([WatchVehicle(id: "1", name: "Zoe", soc: 40)], s.vehicles)
        XCTAssertTrue(s.demo)
    }

    func testSnapshotWithoutConnectionKeepsTime() async {
        struct Down: HTTPTransport {
            func perform(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) { throw URLError(.notConnectedToInternet) }
        }
        let at = instant("2026-12-24T12:05:00Z")
        let s = await api(Down()).watchSnapshot(old: WatchSnapshot(updatedAt: at, vehicles: []))
        XCTAssertEqual(WatchSnapshot(updatedAt: at, error: "keine Verbindung", vehicles: []), s)
    }

    // MARK: Anmeldung

    func testLoginSurvivesTransfer() throws {
        XCTAssertEqual(login, WatchLogin.decode(try login.encoded()))
        XCTAssertNil(WatchLogin.decode(Data("kaputt".utf8)))
        var broken = login
        broken.refreshToken = ""
        XCTAssertNil(WatchLogin.decode(try broken.encoded()))
    }

    private func sessionServer() -> FakeTransport {
        let t = server(["/api/v1/auth/me/app-sessions": #"{"id":"s2","refresh_token":"r2"}"#])
        t.on { $0.httpMethod == "DELETE" ? .init(status: 204, body: "") : nil }
        return t
    }

    private func deleted(_ t: FakeTransport) -> [String] {
        t.requests.filter { $0.httpMethod == "DELETE" }.map { $0.url!.lastPathComponent }
    }

    func testConnectCreatesOwnSessionAndDropsReplacedOne() async throws {
        let t = sessionServer()
        try await api(t).connectWatch(demo: false) { sent in
            XCTAssertEqual(WatchLogin(server: "http://ems.local", username: "anna", role: "user", refreshToken: "r2", sessionId: "s2"), sent)
            return WatchLoginReply(ok: true, replacedSession: "s1")
        }
        XCTAssertEqual(["s1"], deleted(t))
    }

    func testConnectDropsSessionIfWatchDoesNotAnswer() async {
        let t = sessionServer()
        do {
            try await api(t).connectWatch(demo: false) { _ in throw URLError(.timedOut) }
            XCTFail()
        } catch {
            XCTAssertEqual(["s2"], deleted(t))
        }
    }

    func testDemoSharesPublicSession() async throws {
        let t = sessionServer()
        try await api(t).connectWatch(demo: true) { sent in
            XCTAssertEqual("r0", sent.refreshToken)
            XCTAssertTrue(sent.demo)
            return WatchLoginReply(ok: true, replacedSession: "s1")
        }
        XCTAssertTrue(t.requests.isEmpty)
    }

    func testRejectedOldTokenKeepsNewLogin() {
        let storage = MemoryWatchStorage()
        XCTAssertFalse(storage.snapshot.loggedIn)
        XCTAssertTrue(storage.save(login))
        XCTAssertTrue(storage.snapshot.loggedIn)
        let old = WatchSessionStore(storage)
        var new = login
        new.refreshToken = "r2"
        XCTAssertTrue(storage.save(new))
        old.clearLogin()
        XCTAssertNil(old.refreshToken)
        XCTAssertEqual("r2", storage.login?.refreshToken)
        WatchSessionStore(storage).clearLogin()
        XCTAssertNil(storage.login)
    }

    func testDemoTransportSendsNothingButReads() async throws {
        let t = FakeTransport()
        let demo = WatchTransport(base: t, timeout: 5, demo: true)
        func status(_ method: String, _ path: String) async throws -> Int {
            var r = URLRequest(url: URL(string: "http://ems.local" + path)!)
            r.httpMethod = method
            return try await demo.perform(r).1.statusCode
        }
        let blocked = try await status("POST", "/api/v1/vehicles/authorize")
        XCTAssertEqual(403, blocked)
        XCTAssertTrue(t.requests.isEmpty)
        _ = try await status("GET", "/api/v1/vehicles")
        _ = try await status("POST", "/api/v1/auth/refresh")
        XCTAssertEqual(2, t.requests.count)
        XCTAssertEqual(5, t.requests[0].timeoutInterval)
    }
}
