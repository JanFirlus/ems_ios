import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
#if canImport(Security)
import Security
#endif

/// Anmeldung, die das iPhone per WatchConnectivity an die Uhr gibt (nur an die eigene App auf der gekoppelten Uhr).
/// [refreshToken] gehört zu einer eigenen EMS-Sitzung der Uhr und ist unter „Angemeldete Geräte“ einzeln widerrufbar.
public struct WatchLogin: Codable, Equatable, Sendable {
    public var server: String
    public var username: String
    public var role: String
    public var refreshToken: String
    /// Sitzung der Uhr im EMS, nil in der Demo (dort teilen sich alle eine Anmeldung).
    public var sessionId: String?
    public var demo: Bool

    public init(server: String, username: String, role: String, refreshToken: String, sessionId: String? = nil, demo: Bool = false) {
        self.server = server
        self.username = username
        self.role = role
        self.refreshToken = refreshToken
        self.sessionId = sessionId
        self.demo = demo
    }

    public func encoded() throws -> Data { try JSONEncoder().encode(self) }

    /// nil = unbrauchbar
    public static func decode(_ data: Data) -> WatchLogin? {
        guard let login = try? JSONDecoder().decode(WatchLogin.self, from: data),
              login.server.nonBlank != nil, login.refreshToken.nonBlank != nil else { return nil }
        return login
    }
}

/// Antwort der Uhr. [replacedSession] = frühere Sitzung dieser Uhr, das iPhone meldet sie im EMS ab.
public struct WatchLoginReply: Codable, Equatable, Sendable {
    public var ok: Bool
    public var replacedSession: String?

    public init(ok: Bool, replacedSession: String? = nil) {
        self.ok = ok
        self.replacedSession = replacedSession
    }
}

/// POST /api/v1/auth/me/app-sessions: eigene Anmeldung für ein weiteres Gerät.
struct AppSessionCreated: Decodable, Sendable {
    let id: String
    let refresh_token: String
}

public extension EmsApi {
    private static let sessionsPath = "/api/v1/auth/me/app-sessions"

    /// Uhr anmelden: eigene Sitzung im EMS anlegen und mit [send] hinüberschicken. Bestätigt die Uhr nicht,
    /// wird die Sitzung wieder gelöscht. In der Demo bekommt die Uhr die gemeinsame, öffentliche Anmeldung.
    func connectWatch(demo: Bool, send: @Sendable (WatchLogin) async throws -> WatchLoginReply) async throws {
        guard let server = store.serverUrl, let own = store.refreshToken else { throw AuthExpiredError() }
        var login = WatchLogin(server: server, username: store.username ?? "", role: role, refreshToken: own, demo: demo)
        if !demo {
            let session: AppSessionCreated
            do {
                session = try await self.send("POST", Self.sessionsPath, body: ["device_name": "Apple Watch"])
            } catch let e as ApiException where e.code == 404 || e.code == 405 {
                throw ApiException(e.code, "Dieses EMS kann keine Uhr anmelden. Bitte ems-stack aktualisieren.")
            }
            login.sessionId = session.id
            login.refreshToken = session.refresh_token
        }
        let reply: WatchLoginReply
        do {
            reply = try await send(login)
            if !reply.ok { throw ApiException(0, "Die Uhr konnte die Anmeldung nicht speichern.") }
        } catch {
            if let id = login.sessionId { await dropSession(id) }
            throw error
        }
        if !demo, let old = reply.replacedSession, old != login.sessionId { await dropSession(old) }
    }

    /// Scheitert das, bleibt die Sitzung unter „Angemeldete Geräte“ stehen und lässt sich dort abmelden.
    private func dropSession(_ id: String) async {
        _ = try? await sendRaw("DELETE", Self.sessionsPath + "/" + EmsApi.pathEnc(id))
    }
}

/// Ablage für Anmeldung und letzten Stand, gemeinsam für App und Komplikation der Uhr bzw. App und Widgets des iPhones.
public protocol WatchStorage: AnyObject, Sendable {
    func read(_ key: String) -> Data?
    @discardableResult
    func write(_ key: String, _ value: Data?) -> Bool
}

public extension WatchStorage {
    var login: WatchLogin? { read("login").flatMap(WatchLogin.decode) }

    var snapshot: WatchSnapshot {
        guard let login else { return WatchSnapshot(loggedIn: false) }
        return read("snapshot").flatMap { try? JSONDecoder().decode(WatchSnapshot.self, from: $0) }
            ?? WatchSnapshot(demo: login.demo)
    }

    /// Neue Anmeldung übernehmen, der alte Stand gehört zur alten.
    func save(_ login: WatchLogin) -> Bool {
        guard let data = try? login.encoded(), write("login", data) else { return false }
        clearCache()
        return true
    }

    func clearCache() {
        for key in ["snapshot", "prices", "day"] { write(key, nil) }
    }

    func save(_ snapshot: WatchSnapshot) {
        write("snapshot", try? JSONEncoder().encode(snapshot))
    }
}

/// Sitzung für einen EmsApi der Uhr. Hält die Anmeldung fest, mit der sie angelegt wurde: Lehnt das EMS einen alten
/// Token ab, während das iPhone gerade neu verbindet, bleibt die neue Anmeldung stehen.
public final class WatchSessionStore: SessionStore, @unchecked Sendable {
    private let storage: WatchStorage
    private let lock = NSLock()
    private var login: WatchLogin?

    public init(_ storage: WatchStorage) {
        self.storage = storage
        login = storage.login
    }

    private func get(_ key: KeyPath<WatchLogin, String>) -> String? { lock.withLock { login?[keyPath: key] } }

    private func set(_ key: WritableKeyPath<WatchLogin, String>, _ value: String?) {
        lock.withLock { if let value { login?[keyPath: key] = value } }
    }

    public var serverUrl: String? { get { get(\.server) } set { set(\.server, newValue) } }
    public var username: String? { get { get(\.username) } set { set(\.username, newValue) } }
    public var role: String? { get { get(\.role) } set { set(\.role, newValue) } }
    public var refreshToken: String? { get { get(\.refreshToken) } set { set(\.refreshToken, newValue) } }

    public func clearLogin() {
        lock.withLock {
            if let login, storage.login?.refreshToken == login.refreshToken {
                storage.write("login", nil)
                storage.clearCache()
            }
            login = nil
        }
    }
}

/// Netzzugriff der Uhr: kurze Wartezeit, und in der Demo geht nur Lesendes und die Anmeldung hinaus.
public struct WatchTransport: HTTPTransport {
    private let base: HTTPTransport
    private let timeout: TimeInterval
    private let demo: Bool

    public init(base: HTTPTransport = URLSessionTransport(), timeout: TimeInterval, demo: Bool) {
        self.base = base
        self.timeout = timeout
        self.demo = demo
    }

    public func perform(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        if demo, let url = request.url, request.httpMethod != "GET", !url.path.hasSuffix("/api/v1/auth/refresh"),
           let response = HTTPURLResponse(url: url, statusCode: 403, httpVersion: nil, headerFields: nil) {
            return (Data(#"{"detail":"Die Demo ist nur zum Ansehen."}"#.utf8), response)
        }
        var request = request
        request.timeoutInterval = timeout
        return try await base.perform(request)
    }
}

public extension EmsApi {
    /// API-Client von Uhr und Widgets mit der gespeicherten Anmeldung.
    static func watch(_ storage: WatchStorage, timeout: TimeInterval, onLoggedOut: @escaping @Sendable () -> Void = {}) -> EmsApi {
        EmsApi(store: WatchSessionStore(storage),
               transport: WatchTransport(timeout: timeout, demo: storage.login?.demo ?? false),
               onLoggedOut: onLoggedOut)
    }
}

#if canImport(Security)
/// Schlüsselbund von Uhr und Widgets (nur dieses Gerät, nach dem ersten Entsperren). App und Komplikation nennen in ihren
/// Entitlements dieselbe Zugriffsgruppe als einzige, damit ist sie für beide der Standard.
public final class WatchKeychain: WatchStorage, @unchecked Sendable {
    private let lock = NSLock()
    private let service: String

    public init(service: String = "de.firlus.ems.watch") { self.service = service }

    private func query(_ key: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: key]
    }

    public func read(_ key: String) -> Data? {
        lock.withLock {
            var q = query(key)
            q[kSecReturnData as String] = true
            q[kSecMatchLimit as String] = kSecMatchLimitOne
            var item: CFTypeRef?
            return SecItemCopyMatching(q as CFDictionary, &item) == errSecSuccess ? item as? Data : nil
        }
    }

    @discardableResult
    public func write(_ key: String, _ value: Data?) -> Bool {
        lock.withLock {
            guard let value else {
                let status = SecItemDelete(query(key) as CFDictionary)
                return status == errSecSuccess || status == errSecItemNotFound
            }
            // Erst ändern, dann anlegen: die Komplikation sieht so nie einen fehlenden Eintrag
            let status = SecItemUpdate(query(key) as CFDictionary, [kSecValueData as String: value] as CFDictionary)
            if status != errSecItemNotFound { return status == errSecSuccess }
            var q = query(key)
            q[kSecValueData as String] = value
            q[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            return SecItemAdd(q as CFDictionary, nil) == errSecSuccess
        }
    }
}
#endif
