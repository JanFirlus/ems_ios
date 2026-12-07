import EMSCore
import SwiftUI

@main
struct EMSApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .tint(EmsColor.primary)
        }
    }
}

/// App-Zustand: API-Client mit Schlüsselbund-Sitzung. Login und Bereiche folgen in Phase 3+.
@MainActor
@Observable
final class AppModel {
    let store: SessionStore
    let api: EmsApi
    private(set) var loggedIn: Bool
    let demo: Demo.Access?

    init() {
        let store = KeychainSessionStore()
        self.store = store
        demo = Demo.configured()
        loggedIn = store.refreshToken != nil && store.serverUrl != nil
        let relay = LogoutRelay()
        api = EmsApi(store: store, onLoggedOut: { relay.fire() })
        relay.model = self
    }

    func logout() async {
        await api.logout()
        loggedIn = false
    }
}

/// Reicht "Sitzung abgelaufen" vom API-Client an das Modell weiter.
final class LogoutRelay: @unchecked Sendable {
    weak var model: AppModel?

    func fire() {
        Task { @MainActor [weak self] in self?.model?.markLoggedOut() }
    }
}

extension AppModel {
    func markLoggedOut() { loggedIn = false }
}

struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ZStack {
            EmsColor.background.ignoresSafeArea()
            VStack(spacing: 24) {
                Image("BrandMark")
                    .resizable()
                    .frame(width: 96, height: 96)
                    .clipShape(RoundedRectangle(cornerRadius: 22))
                Text("Webservice Firlus")
                    .font(.largeTitle.bold())
                    .foregroundStyle(EmsColor.onBackground)
                SectionCard("Stand der iOS-App") {
                    Text("Datenschicht steht: API-Client, Anmeldung mit Refresh-Token, alle Modelle. Anmeldung und Übersicht folgen als Nächstes.")
                        .foregroundStyle(EmsColor.muted)
                    if model.loggedIn, let user = model.store.username {
                        Text("Angemeldet als \(user)").font(.subheadline)
                    }
                    if model.demo != nil {
                        Text("Demo-Server ist konfiguriert.").font(.subheadline)
                    }
                }
            }
            .padding(24)
        }
    }
}

#Preview {
    RootView().environment(AppModel())
}
