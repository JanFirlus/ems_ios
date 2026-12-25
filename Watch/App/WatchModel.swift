import EMSCore
import Foundation
import WatchConnectivity
import WidgetKit

/// Zustand der Uhren-App (wie WatchState.kt). Anmeldung und letzter Stand liegen im Schlüsselbund, den auch die
/// Komplikation liest.
@MainActor
@Observable
final class WatchModel {
    private(set) var snapshot: WatchSnapshot
    /// Der Client hält den Access-Token im Speicher, nach einer neuen Anmeldung braucht es einen neuen.
    private(set) var api: EmsApi
    var server: String? { snapshot.loggedIn ? api.store.serverUrl : nil }

    @ObservationIgnored private let storage: WatchStorage
    @ObservationIgnored private var running: Task<Void, Never>?
    @ObservationIgnored private var receiver: LoginReceiver?

    init(storage: WatchStorage = WatchKeychain()) {
        #if DEBUG
        // Oberflächentests: Anmeldung ohne gekoppeltes iPhone
        if let json = ProcessInfo.processInfo.environment["EMS_WATCH_LOGIN"] {
            storage.write("login", nil)
            if let login = WatchLogin.decode(Data(json.utf8)) { _ = storage.save(login) }
        }
        #endif
        self.storage = storage
        snapshot = storage.snapshot
        api = EmsApi.watch(storage, timeout: 20)
        connectApi()
        receiver = LoginReceiver { [weak self] in self?.login($0) ?? WatchLoginReply(ok: false) }
    }

    /// Neuer Client, der eine vom EMS abgelehnte Anmeldung meldet.
    private func connectApi() {
        let relay = Relay()
        let api = EmsApi.watch(storage, timeout: 20) { Task { @MainActor in relay.fire() } }
        relay.action = { [weak self, weak api] in
            guard let self, self.api === api else { return }
            self.snapshot = WatchSnapshot(loggedIn: false)
            WidgetCenter.shared.reloadAllTimelines()
        }
        self.api = api
    }

    /// Abruf starten oder an den laufenden anhängen.
    func refresh() async {
        if let running { return await running.value }
        let used = api
        let task = Task {
            let fresh = await used.watchSnapshot(old: snapshot)
            // Zwischendurch ab- oder neu angemeldet: Das Ergebnis gehört zur alten Sitzung.
            guard used === api else { return }
            running = nil
            guard used.isLoggedIn else { return }
            snapshot = fresh
            storage.save(fresh)
        }
        running = task
        await task.value
    }

    private func login(_ login: WatchLogin) -> WatchLoginReply {
        let old = storage.login?.sessionId
        guard storage.save(login) else { return WatchLoginReply(ok: false) }
        running = nil
        connectApi()
        snapshot = storage.snapshot
        WidgetCenter.shared.reloadAllTimelines()
        Task { await refresh() }
        return WatchLoginReply(ok: true, replacedSession: old)
    }

    @MainActor
    private final class Relay {
        var action: (() -> Void)?
        nonisolated init() {}
        func fire() { action?() }
    }
}

/// Nimmt die Anmeldung vom iPhone an (Konto → Apple Watch → Verbinden).
private final class LoginReceiver: NSObject, WCSessionDelegate {
    private let onLogin: @MainActor (WatchLogin) async -> WatchLoginReply

    init(onLogin: @escaping @MainActor (WatchLogin) async -> WatchLoginReply) {
        self.onLogin = onLogin
        super.init()
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {}

    func session(_ session: WCSession, didReceiveMessageData messageData: Data, replyHandler: @escaping (Data) -> Void) {
        let onLogin = onLogin
        Task { @MainActor in
            var reply = WatchLoginReply(ok: false)
            if let login = WatchLogin.decode(messageData) { reply = await onLogin(login) }
            replyHandler((try? JSONEncoder().encode(reply)) ?? Data())
        }
    }
}
