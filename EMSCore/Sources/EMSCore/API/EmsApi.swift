import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// HTTP-Fehler des EMS. code 0 = nicht erreichbar / ungültige Adresse.
/// body = Antworttext des Servers (für strukturierte Fehler wie bei der Fahrzeugfreigabe).
public struct ApiException: Error, LocalizedError, Equatable, Sendable {
    public let code: Int
    public let message: String
    public let body: String?

    public init(_ code: Int, _ message: String, body: String? = nil) {
        self.code = code
        self.message = message
        self.body = body
    }

    public var errorDescription: String? { message }
}

public struct AuthExpiredError: Error, LocalizedError, Equatable, Sendable {
    public init() {}
    public var errorDescription: String? { "Anmeldung abgelaufen, bitte neu anmelden" }
}

/// Passwort stimmt, 2FA ist aktiv: Code aus der Authenticator-App (oder Wiederherstellungscode) nötig.
public struct OtpRequiredError: Error, LocalizedError, Equatable, Sendable {
    public let message: String
    public var errorDescription: String? { message }
}

/// Austauschbarer HTTP-Transport (URLSession in der App, Attrappe in Tests).
public protocol HTTPTransport: Sendable {
    func perform(_ request: URLRequest) async throws -> (Data, HTTPURLResponse)
}

public struct URLSessionTransport: HTTPTransport {
    private let session: URLSession

    public init() {
        let config = URLSessionConfiguration.ephemeral
        // KI-Antworten mit Tool-Aufrufen können dauern.
        config.timeoutIntervalForRequest = 120
        config.waitsForConnectivity = false
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        session = URLSession(configuration: config)
    }

    public func perform(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        return (data, http)
    }
}

/// Schlanker Client für die EMS-REST-API (/api/v1/...).
///
/// Auth: Login über /auth/app-login liefert einen kurzlebigen Access-Token und einen Refresh-Token.
/// Der Access-Token lebt nur im Speicher und wird kurz vor Ablauf bzw. nach einem 401 über
/// /auth/refresh erneuert – parallele Requests teilen sich dabei einen Refresh. Wird der
/// Refresh-Token abgelehnt (Gerät im Dashboard abgemeldet, Passwort geändert), meldet sich die App ab.
public actor EmsApi {
    public nonisolated let store: SessionStore
    private let transport: HTTPTransport
    private let onLoggedOut: @Sendable () -> Void
    private let clock: @Sendable () -> Date

    private var accessToken: String?
    private var accessValidUntil = Date.distantPast
    private var refreshTask: Task<String, Error>?

    /// Anfang der Meldung, wenn gar keine Antwort kam.
    static let unreachable = "EMS nicht erreichbar"

    public static let decoder = JSONDecoder()
    public static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.outputFormatting = [.withoutEscapingSlashes]
        return e
    }()

    public init(
        store: SessionStore,
        transport: HTTPTransport = URLSessionTransport(),
        clock: @escaping @Sendable () -> Date = { Date() },
        onLoggedOut: @escaping @Sendable () -> Void = {}
    ) {
        self.store = store
        self.transport = transport
        self.clock = clock
        self.onLoggedOut = onLoggedOut
    }

    public nonisolated var role: String { store.role ?? "user" }
    /// Refresh-Token dieser App – beim Einschalten der 2FA bleibt diese Sitzung angemeldet.
    public nonisolated var refreshToken: String? { store.refreshToken }
    public nonisolated var isAdmin: Bool { role == "admin" }
    public nonisolated var isLoggedIn: Bool { store.refreshToken != nil && store.serverUrl != nil }

    // MARK: Login / Logout

    /// Mit aktiver 2FA antwortet der Server ohne/mit falschem otp 401 und otp_required ->
    /// OtpRequiredError; die Oberfläche fragt den Code ab und ruft login erneut auf.
    @discardableResult
    public func login(server serverInput: String, username: String, password: String, deviceName: String,
                      otp: String? = nil) async throws -> AppToken {
        guard let server = EmsApi.normalizeServerUrl(serverInput) else { throw ApiException(0, "Ungültige Server-Adresse") }
        var body: JSONObject = [
            "username": .string(username.trimmed),
            "password": .string(password),
            "device_name": .string(deviceName),
        ]
        if let otp, otp.nonBlank != nil { body["otp"] = .string(otp.trimmed) }
        let data: Data
        do {
            data = try await execute("POST", server, "/api/v1/auth/app-login", body: try EmsApi.encoder.encode(body), token: nil)
        } catch let e as ApiException where e.code == 401 && EmsApi.isOtpRequired(e.body) {
            throw OtpRequiredError(message: e.message)
        }
        let token = try decode(AppToken.self, data)
        guard let refresh = token.refreshToken else {
            throw ApiException(0, "Der Server unterstützt keine App-Anmeldung. Bitte EMS aktualisieren.")
        }
        store.serverUrl = server
        store.username = token.username.isEmpty ? username.trimmed : token.username
        store.role = token.role
        store.refreshToken = refresh
        rememberAccess(token)
        return token
    }

    public func logout() async {
        if let refresh = store.refreshToken, let server = store.serverUrl {
            let body = try? EmsApi.encoder.encode(["refresh_token": refresh])
            _ = try? await execute("POST", server, "/api/v1/auth/app-logout", body: body, token: nil)
        }
        forgetSession()
    }

    private func forgetSession() {
        accessToken = nil
        accessValidUntil = .distantPast
        refreshTask?.cancel()
        refreshTask = nil
        store.clearLogin()
    }

    // MARK: Token-Verwaltung

    private func rememberAccess(_ token: AppToken) {
        accessToken = token.accessToken
        // 60 s Puffer, damit kein Request mit gerade ablaufendem Token rausgeht.
        accessValidUntil = clock().addingTimeInterval(Double(max(token.expiresIn - 60, 30)))
        store.role = token.role
    }

    /// Gültiger Access-Token; rejected = Token, den der Server gerade mit 401 abgelehnt hat.
    private func validToken(rejected: String? = nil) async throws -> String {
        // Noch gültig und nicht der abgelehnte (ein paralleler Request hat evtl. schon erneuert).
        if let current = accessToken, current != rejected, clock() < accessValidUntil { return current }
        if let running = refreshTask { return try await running.value }
        let task = Task { try await self.performRefresh() }
        refreshTask = task
        defer { refreshTask = nil }
        return try await task.value
    }

    private func performRefresh() async throws -> String {
        guard let refresh = store.refreshToken, let server = store.serverUrl else { throw loggedOut() }
        let data: Data
        do {
            data = try await execute("POST", server, "/api/v1/auth/refresh",
                                     body: try EmsApi.encoder.encode(["refresh_token": refresh]), token: nil)
        } catch let e as ApiException where e.code == 401 {
            throw loggedOut()
        }
        let token = try decode(AppToken.self, data)
        rememberAccess(token)
        return token.accessToken
    }

    private func loggedOut() -> AuthExpiredError {
        forgetSession()
        onLoggedOut()
        return AuthExpiredError()
    }

    // MARK: Requests

    /// Request mit Anmeldung; bei 401 einmal mit erneuertem Token wiederholen.
    @discardableResult
    public func request(_ method: String, _ path: String, body: Data? = nil, accept: Bool = true) async throws -> Data {
        guard let server = store.serverUrl else { throw loggedOut() }
        let token = try await validToken()
        do {
            return try await execute(method, server, path, body: body, token: token, accept: accept)
        } catch let e as ApiException where e.code == 401 {
            let fresh = try await validToken(rejected: token)
            return try await execute(method, server, path, body: body, token: fresh, accept: accept)
        }
    }

    public func get<T: Decodable>(_ path: String, as type: T.Type = T.self) async throws -> T {
        try decode(T.self, try await request("GET", path))
    }

    public func send<B: Encodable, T: Decodable>(_ method: String, _ path: String, body: B, as type: T.Type = T.self) async throws -> T {
        try decode(T.self, try await request(method, path, body: try EmsApi.encoder.encode(body)))
    }

    /// Request mit frei gebautem JSON-Body (Preissteuerung, §14a, Gerätekontakte); Antwort roh.
    @discardableResult
    public func sendRaw(_ method: String, _ path: String, body: JSONObject? = nil) async throws -> Data {
        try await request(method, path, body: try body.map { try EmsApi.encoder.encode($0) })
    }

    /// Binäre Antwort (z. B. PDF/CSV-Export der Ladeabrechnung).
    public func download(_ path: String) async throws -> Data {
        try await request("GET", path, accept: false)
    }

    /// Ohne Anmeldung (z. B. GET /api/v1/demo vor dem Login).
    public func getPublic<T: Decodable>(server: String, _ path: String, as type: T.Type = T.self) async throws -> T {
        try decode(T.self, try await execute("GET", server, path, body: nil, token: nil))
    }

    private nonisolated func decode<T: Decodable>(_ type: T.Type, _ data: Data) throws -> T {
        do {
            return try EmsApi.decoder.decode(T.self, from: data)
        } catch {
            throw ApiException(0, "Unerwartete Antwort vom EMS (\(T.self)): \(EmsApi.describe(error))")
        }
    }

    private func execute(_ method: String, _ server: String, _ path: String, body: Data?, token: String?,
                         accept: Bool = true) async throws -> Data {
        guard let url = URL(string: server + path) else { throw ApiException(0, "Ungültige Adresse: \(server + path)") }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.timeoutInterval = 120
        if accept { req.setValue("application/json", forHTTPHeaderField: "Accept") }
        if let body {
            req.httpBody = body
            req.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        } else if method != "GET" && method != "DELETE" {
            req.httpBody = Data()
            req.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        }
        if let token { req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        let data: Data
        let response: HTTPURLResponse
        do {
            (data, response) = try await transport.perform(req)
        } catch is CancellationError {
            throw CancellationError()
        } catch let e as URLError where e.code == .cancelled {
            throw CancellationError()
        } catch {
            throw ApiException(0, "\(EmsApi.unreachable): \(error.localizedDescription)")
        }
        guard (200..<300).contains(response.statusCode) else {
            let text = String(data: data, encoding: .utf8) ?? ""
            throw ApiException(response.statusCode, EmsApi.errorMessage(response.statusCode, text), body: text)
        }
        return data
    }

    // MARK: Hilfsfunktionen (rein, testbar)

    static func errorMessage(_ code: Int, _ text: String) -> String {
        if let detail = JSONValue.parse(text)?["detail"], detail != .null {
            switch detail {
            // Hersteller-Zugang: {"message": …, "type": …}
            case .object where detail["message"]?.stringValue != nil: return detail["message"]?.stringValue ?? ""
            case .object, .array: return detail.jsonText
            default: if let s = detail.stringValue { return s }
            }
        }
        switch code {
        case 401: return "Nicht angemeldet"
        case 403: return "Keine Berechtigung (Admin-Rechte nötig)"
        case 404: return "Nicht gefunden – passt die Server-Adresse?"
        case 502, 503, 504: return "EMS nicht verfügbar (\(code))"
        default: return "Fehler \(code)"
        }
    }

    static func describe(_ error: Error) -> String {
        switch error {
        case DecodingError.keyNotFound(let key, _): return "Feld \(key.stringValue) fehlt"
        case DecodingError.typeMismatch(_, let ctx), DecodingError.valueNotFound(_, let ctx):
            return "Feld \(ctx.codingPath.map(\.stringValue).joined(separator: ".")) hat falschen Typ"
        case DecodingError.dataCorrupted: return "kein gültiges JSON"
        default: return error.localizedDescription
        }
    }

    /// "192.168.1.20:8090" -> "http://192.168.1.20:8090",
    /// "https://ems.example.de/ems/" -> "https://ems.example.de/ems".
    /// Ein Pfad-Präfix (Reverse-Proxy unter Unterpfad) bleibt erhalten.
    public static func normalizeServerUrl(_ input: String) -> String? {
        var url = input.trimmed
        if url.isEmpty { return nil }
        let lower = url.lowercased()
        if !lower.hasPrefix("http://") && !lower.hasPrefix("https://") { url = "http://" + url }
        url = url.trimmingTrailing("/")
        // Wer versehentlich die Dashboard- oder API-Adresse einträgt.
        url = url.removingSuffix("/api/v1").removingSuffix("/index.html").trimmingTrailing("/")
        guard let c = URLComponents(string: url), let scheme = c.scheme?.lowercased(),
              scheme == "http" || scheme == "https", let host = c.host, !host.isEmpty,
              c.query == nil, c.fragment == nil else { return nil }
        return url
    }

    /// 401-Antwort des Logins: {"otp_required": true} = Passwort ok, 2FA-Code fehlt/falsch.
    public static func isOtpRequired(_ body: String?) -> Bool {
        guard let body, body.nonBlank != nil else { return false }
        return JSONValue.parse(body)?["otp_required"]?.stringValue == "true"
    }

    /// http:// außerhalb privater Netze -> Hinweis beim Login.
    public static func isInsecurePublic(_ url: String) -> Bool {
        guard let c = URLComponents(string: url), let host = c.host?.lowercased(), !host.isEmpty else { return false }
        if c.scheme?.lowercased() == "https" { return false }
        func matches(_ p: String) -> Bool { host.range(of: p, options: .regularExpression) != nil }
        let privateHost = host == "localhost" || host.hasSuffix(".local") || host.hasSuffix(".lan") ||
            host.hasSuffix(".home") || host.hasSuffix(".fritz.box") || !host.contains(".") ||
            host.hasPrefix("10.") || host.hasPrefix("192.168.") || host.hasPrefix("127.") ||
            matches(#"^172\.(1[6-9]|2\d|3[01])\."#) ||
            matches(#"^100\.(6[4-9]|[7-9]\d|1[01]\d|12[0-7])\."#)
        return !privateHost
    }
}
