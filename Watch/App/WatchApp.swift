import EMSCore
import SwiftUI
import WidgetKit

@main
struct WatchApp: App {
    @State private var model = WatchModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            NavigationStack { HomeView() }
                .environment(model)
                .tint(WatchColor.gold)
                // Startet neu, sobald das iPhone die Anmeldung schickt
                .task(id: PollKey(active: scenePhase == .active, loggedIn: model.snapshot.loggedIn)) {
                    guard scenePhase == .active else { return }
                    while !Task.isCancelled && model.snapshot.loggedIn {
                        await model.refresh()
                        try? await Task.sleep(for: .seconds(10))
                    }
                }
        }
        .onChange(of: scenePhase) { _, phase in
            // Komplikation mit dem Stand der App neu zeichnen
            if phase == .background { WidgetCenter.shared.reloadAllTimelines() }
        }
    }

    private struct PollKey: Equatable {
        let active: Bool
        let loggedIn: Bool
    }
}
