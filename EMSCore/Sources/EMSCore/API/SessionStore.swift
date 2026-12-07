import Foundation
#if canImport(Security)
import Security
#endif

/// Server-Adresse und Anmeldung. Das Passwort wird nie gespeichert, nur der Refresh-Token des EMS.
public protocol SessionStore: AnyObject, Sendable {
    var serverUrl: String? { get set }
    var username: String? { get set }
    var role: String? { get set }
    var refreshToken: String? { get set }
    func clearLogin()
}

/// Für Tests und Vorschauen.
public final class InMemorySessionStore: SessionStore, @unchecked Sendable {
    private let lock = NSLock()
    private var values: [String: String] = [:]

    public init(serverUrl: String? = nil, username: String? = nil, role: String? = nil, refreshToken: String? = nil) {
        values["server"] = serverUrl
        values["user"] = username
        values["role"] = role
        values["refresh"] = refreshToken
    }

    private func read(_ k: String) -> String? { lock.withLock { values[k] } }
    private func write(_ k: String, _ v: String?) { lock.withLock { values[k] = v } }

    public var serverUrl: String? { get { read("server") } set { write("server", newValue) } }
    public var username: String? { get { read("user") } set { write("user", newValue) } }
    public var role: String? { get { read("role") } set { write("role", newValue) } }
    public var refreshToken: String? { get { read("refresh") } set { write("refresh", newValue) } }

    /// Wie in der Android-App: Server und Name bleiben fürs nächste Anmelden stehen.
    public func clearLogin() {
        lock.withLock {
            values["refresh"] = nil
            values["role"] = nil
        }
    }
}

#if canImport(Security)
/// Server, Name und Rolle in UserDefaults, der Refresh-Token im Schlüsselbund
/// (nur dieses Gerät, nach dem ersten Entsperren, kein iCloud-Sync, kein Backup auf andere Geräte).
public final class KeychainSessionStore: SessionStore, @unchecked Sendable {
    private let defaults: UserDefaults
    private let service: String
    private let lock = NSLock()

    public init(defaults: UserDefaults = .standard, service: String = "de.firlus.ems.session") {
        self.defaults = defaults
        self.service = service
    }

    public var serverUrl: String? {
        get { defaults.string(forKey: "ems.server") }
        set { defaults.set(newValue, forKey: "ems.server") }
    }

    public var username: String? {
        get { defaults.string(forKey: "ems.user") }
        set { defaults.set(newValue, forKey: "ems.user") }
    }

    public var role: String? {
        get { defaults.string(forKey: "ems.role") }
        set { defaults.set(newValue, forKey: "ems.role") }
    }

    public var refreshToken: String? {
        get { lock.withLock { readToken() } }
        set { lock.withLock { writeToken(newValue) } }
    }

    public func clearLogin() {
        refreshToken = nil
        role = nil
    }

    private var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: "refresh_token"]
    }

    private func readToken() -> String? {
        var q = query
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &item) == errSecSuccess, let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private func writeToken(_ token: String?) {
        SecItemDelete(query as CFDictionary)
        guard let token else { return }
        var q = query
        q[kSecValueData as String] = Data(token.utf8)
        q[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(q as CFDictionary, nil)
    }
}
#endif
