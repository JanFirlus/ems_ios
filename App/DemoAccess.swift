import EMSCore
import Foundation

/// Demo-Anlage zum Ansehen: ohne Eingabe von Zugangsdaten, ohne Änderungen.
///
/// Die Oberfläche blendet alles Schreibende aus. Zusätzlich hält dieser Transport jeden schreibenden
/// Aufruf an den Demo-Server zurück, nur An- und Abmelden geht durch. Andere Server sind nicht betroffen.
struct DemoReadOnlyTransport: HTTPTransport {
    static let message = "Die Demo ist nur zum Ansehen."
    private static let session = ["/api/v1/auth/app-login", "/api/v1/auth/refresh", "/api/v1/auth/app-logout"]

    let base: HTTPTransport
    let demoUrl: String?

    func perform(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        if let url = request.url, blocks(url, request.httpMethod ?? "GET"),
           let response = HTTPURLResponse(url: url, statusCode: 403, httpVersion: nil,
                                          headerFields: ["Content-Type": "application/json"]) {
            return (try JSONEncoder().encode(["detail": Self.message]), response)
        }
        var request = request
        // Demo-Server aus: nicht zwei Minuten auf die Anmeldung warten
        if let demoUrl, request.url?.absoluteString.hasPrefix(demoUrl + "/api/v1/auth/app-login") == true {
            request.timeoutInterval = 20
        }
        return try await base.perform(request)
    }

    private func blocks(_ url: URL, _ method: String) -> Bool {
        guard let demoUrl, url.absoluteString.hasPrefix(demoUrl + "/") else { return false }
        return !["GET", "HEAD"].contains(method.uppercased()) && !Self.session.contains { url.path.hasSuffix($0) }
    }
}

/// Sitzungsspeicher, der in der Demo immer die Rolle "user" meldet, egal was der Server vergibt.
final class DemoAwareStore: SessionStore, @unchecked Sendable {
    private let base: SessionStore
    private let demoUrl: String?

    init(_ base: SessionStore, demoUrl: String?) {
        self.base = base
        self.demoUrl = demoUrl
    }

    var isDemo: Bool { demoUrl != nil && base.serverUrl == demoUrl }
    var serverUrl: String? { get { base.serverUrl } set { base.serverUrl = newValue } }
    var username: String? { get { base.username } set { base.username = newValue } }
    var role: String? { get { isDemo ? "user" : base.role } set { base.role = newValue } }
    var refreshToken: String? { get { base.refreshToken } set { base.refreshToken = newValue } }
    func clearLogin() { base.clearLogin() }
}

/// Eigener Server und Benutzername, solange die Demo läuft: Nach dem Abmelden steht auf der Anmeldung
/// wieder die eigene Adresse und nicht die der Demo.
enum OwnServer {
    private static let serverKey = "ems.own.server"
    private static let userKey = "ems.own.user"

    static func remember(_ store: SessionStore, demoUrl: String?) {
        guard store.serverUrl != demoUrl else { return }
        UserDefaults.standard.set(store.serverUrl, forKey: serverKey)
        UserDefaults.standard.set(store.username, forKey: userKey)
    }

    static func prefill(_ store: SessionStore, demoUrl: String?) -> (server: String, user: String) {
        if let demoUrl, store.serverUrl == demoUrl {
            return (UserDefaults.standard.string(forKey: serverKey) ?? "", UserDefaults.standard.string(forKey: userKey) ?? "")
        }
        return (store.serverUrl ?? "", store.username ?? "")
    }
}
