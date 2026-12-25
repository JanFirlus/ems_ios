import EMSCore
import SwiftUI
import WatchConnectivity

/// Prüft, ob und wie die Uhr das EMS erreicht. Den Weg wählt watchOS selbst (iPhone, WLAN oder Mobilfunk), einzeln
/// ansteuern wie auf der Android-Uhr lässt er sich nicht.
struct ConnectionView: View {
    @Environment(WatchModel.self) private var model
    @State private var result: ConnectionTest.Result?
    @State private var round = 0

    var body: some View {
        List {
            Note(model.server ?? "Noch nicht mit dem iPhone verbunden")
            if let server = model.server {
                if let result {
                    Note(result.detail, color: result.ok ? WatchColor.green : WatchColor.red)
                        .accessibilityIdentifier("connection.result")
                    Note(result.route)
                } else {
                    Note("Wird geprüft …")
                }
                Button("Nochmal testen") { round += 1 }.disabled(result == nil)
                Note("Ohne iPhone testen: dort Bluetooth und WLAN in den Einstellungen ausschalten, dann nochmal testen.")
                    .task(id: round) {
                        result = nil
                        let fresh = await ConnectionTest.run(server)
                        if !Task.isCancelled { result = fresh }
                    }
            }
        }
        .navigationTitle("Verbindung")
    }
}

enum ConnectionTest {
    struct Result {
        let ok: Bool
        let detail: String
        let route: String
    }

    /// /api/v1/health braucht keine Anmeldung, prüft also nur den Weg.
    static func run(_ server: String) async -> Result {
        guard let url = URL(string: server + "/api/v1/health") else {
            return Result(ok: false, detail: "Ungültige Adresse", route: "")
        }
        let metrics = Metrics()
        let session = URLSession(configuration: .ephemeral)
        defer { session.finishTasksAndInvalidate() }
        let phone = WCSession.default.isReachable ? "iPhone in Reichweite" : "iPhone nicht erreichbar"
        let start = ContinuousClock.now
        do {
            let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
            let (_, response) = try await session.data(for: request, delegate: metrics)
            let ms = Int((ContinuousClock.now - start) / .milliseconds(1))
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            let route = metrics.cellular ? "Über Mobilfunk der Uhr" : "Über iPhone oder WLAN, \(phone)"
            return Result(ok: code == 200, detail: code == 200 ? "EMS erreichbar, \(ms) ms" : "Antwort \(code) nach \(ms) ms", route: route)
        } catch {
            return Result(ok: false, detail: "Nicht erreichbar: \(error.localizedDescription)", route: phone)
        }
    }

    private final class Metrics: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
        private let lock = NSLock()
        private var usedCellular = false
        var cellular: Bool { lock.withLock { usedCellular } }

        func urlSession(_ session: URLSession, task: URLSessionTask, didFinishCollecting metrics: URLSessionTaskMetrics) {
            lock.withLock { usedCellular = metrics.transactionMetrics.last?.isCellular ?? false }
        }
    }
}
