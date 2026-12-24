import EMSCore
import SwiftUI
import WatchConnectivity

/// iPhone-Seite der Uhren-App: gekoppelte Uhr finden und ihr die Anmeldung schicken (wie WatchLink.kt).
@MainActor
@Observable
final class WatchLink {
    /// Enthält dieser Build die Uhren-App? Setzt project.watch.yml.
    static let included = Bundle.main.object(forInfoDictionaryKey: "EMSWatchApp") as? Bool ?? false

    private(set) var paired = false
    private(set) var installed = false
    @ObservationIgnored private var delegate: Delegate?

    /// Auf dem iPad gibt es keine Uhr.
    func start() {
        guard Self.included, WCSession.isSupported(), delegate == nil else { return }
        let delegate = Delegate { [weak self] in self?.update() }
        self.delegate = delegate
        WCSession.default.delegate = delegate
        WCSession.default.activate()
    }

    private func update() {
        let session = WCSession.default
        let active = session.activationState == .activated
        paired = active && session.isPaired
        // Erreichbar heißt, die Uhren-App läuft dort. Das iPhone kennt ihre Installation manchmal erst später.
        installed = active && (session.isWatchAppInstalled || session.isReachable)
    }

    nonisolated static func send(_ login: WatchLogin) async throws -> WatchLoginReply {
        let data = try login.encoded()
        guard WCSession.default.activationState == .activated, WCSession.default.isReachable else { throw WatchError.closed }
        let reply: Data = try await withCheckedThrowingContinuation { done in
            WCSession.default.sendMessageData(data, replyHandler: { done.resume(returning: $0) },
                                              errorHandler: { _ in done.resume(throwing: WatchError.noReply) })
        }
        return try JSONDecoder().decode(WatchLoginReply.self, from: reply)
    }

    private enum WatchError: LocalizedError {
        case closed, noReply

        var errorDescription: String? {
            switch self {
            case .closed: return "Öffne zuerst die App auf der Uhr und tippe dann auf Verbinden."
            case .noReply: return "Die Uhr hat nicht geantwortet. App dort öffnen und erneut versuchen."
            }
        }
    }

    private final class Delegate: NSObject, WCSessionDelegate {
        private let onChange: @MainActor () -> Void

        init(onChange: @escaping @MainActor () -> Void) { self.onChange = onChange }

        private func changed() {
            let onChange = onChange
            Task { @MainActor in onChange() }
        }

        func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: Error?) { changed() }
        func sessionWatchStateDidChange(_ session: WCSession) { changed() }
        func sessionReachabilityDidChange(_ session: WCSession) { changed() }
        func sessionDidBecomeInactive(_ session: WCSession) { changed() }
        /// Nutzer hat die Uhr gewechselt: mit der neuen verbinden.
        func sessionDidDeactivate(_ session: WCSession) { session.activate() }
    }
}

/// Konto → Apple Watch: Uhren-App ohne Passworteingabe anmelden.
struct WatchCard: View {
    @Environment(AppModel.self) private var model
    let api: EmsApi
    let installed: Bool
    let onConnected: () -> Void
    @State private var busy = false

    var body: some View {
        SectionCard("Apple Watch") {
            if model.readOnly || model.demoInfo != nil {
                Muted("Zeigt die Demo auch auf der Uhr, nur zum Ansehen.")
            } else {
                Muted("Die Uhr bekommt eine eigene Anmeldung mit deinen Rechten. Unter „Angemeldete Geräte“ kannst du sie jederzeit abmelden.")
            }
            if installed {
                Muted("Öffne die App auf der Uhr und tippe dann hier auf Verbinden.")
                Button(busy ? "Verbinde …" : "Verbinden", action: connect)
                    .buttonStyle(.bordered)
                    .disabled(busy)
                    .accessibilityIdentifier("watch.connect")
            } else {
                Muted("Die Uhren-App ist noch nicht installiert. Du findest sie in der Watch-App auf dem iPhone unter „Verfügbare Apps“.")
            }
        }
    }

    private func connect() {
        busy = true
        let demo = model.readOnly || model.demoInfo != nil
        model.run("Apple Watch ist verbunden", after: { busy = false; onConnected() }) {
            try await api.connectWatch(demo: demo) { try await WatchLink.send($0) }
        }
    }
}
