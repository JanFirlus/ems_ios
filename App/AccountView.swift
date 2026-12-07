import EMSCore
import SwiftUI

/// Konto (vorläufig): Verbindung und Abmelden. 2FA, angemeldete Apps und Funktionen folgen in Phase 5.
struct AccountView: View {
    @Environment(AppModel.self) private var model
    @State private var busy = false

    var body: some View {
        ScreenList(onRefresh: { await model.loadFeatures() }) {
            SectionCard("Verbindung") {
                KeyValue("Server", model.store.serverUrl ?? "–")
                KeyValue("Benutzer", model.store.username ?? "–")
                KeyValue("Rolle", model.api.isAdmin ? "Administrator" : "Benutzer")
                if let demo = model.demoInfo, let message = demo.message { Muted(message) }
            }
            SectionCard("Abmelden") {
                Muted("Meldet diese App am EMS ab und widerruft ihre Anmeldung. Das Passwort ist nicht gespeichert.")
                Button(role: .destructive) {
                    busy = true
                    Task {
                        await model.logout()
                        busy = false
                    }
                } label: {
                    Group {
                        if busy { ProgressView() } else { Text("Abmelden").fontWeight(.semibold) }
                    }
                    .frame(maxWidth: .infinity, minHeight: 34)
                }
                .buttonStyle(.bordered)
                .disabled(busy)
            }
        }
    }
}
