import EMSCore
import SwiftUI

/// Konto (wie AccountScreen.kt): Verbindung, Rolle, Zwei-Faktor-Anmeldung, Hilfe, Funktionen,
/// angemeldete Geräte, Rechtliches und Abmelden.
struct AccountView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    private let api: EmsApi
    @State private var me: Loader<Me>
    @State private var sessions: Loader<[AppSession]>
    @State private var health: Loader<Bool>
    @State private var confirmLogout = false
    @State private var revoke: AppSession?
    @State private var confirmOthers = false
    @State private var watch = WatchLink()

    init(api: EmsApi) {
        self.api = api
        _me = State(initialValue: Loader { try await api.get("/api/v1/auth/me", as: Me.self) })
        _sessions = State(initialValue: Loader { try await api.get("/api/v1/auth/me/app-sessions", as: [AppSession].self) })
        _health = State(initialValue: Loader {
            _ = try await api.sendRaw("GET", "/api/v1/health")
            return true
        })
    }

    private static let roleLabels = ["admin": "Administrator", "installer": "Installateur", "user": "Nutzer"]

    var body: some View {
        ScreenList(onRefresh: refresh) {
            SectionCard("Verbindung") {
                HStack(spacing: 8) {
                    StatusDot(ok: health.data == true && health.error == nil)
                    Text(model.store.serverUrl ?? "–")
                }
                if let e = health.error { Muted(e) }
                Button("Web-Dashboard im Browser öffnen") {
                    if let url = model.store.serverUrl.flatMap({ URL(string: $0 + "/") }) { openURL(url) }
                }
                .buttonStyle(.bordered)
                Muted("Geräte, Einstellungen und Nutzerverwaltung pflegst du im Web-Dashboard.")
            }

            SectionCard("Angemeldet als") {
                let user = me.data
                let role = user?.role ?? api.role
                KeyValue("Benutzer", user?.username ?? model.store.username ?? "–")
                KeyValue("Rolle", model.readOnly ? "Demo, nur ansehen" : Self.roleLabels[role] ?? role)
                if let e = me.error { Muted(e) }
            }

            // Zugang der Demo ist gemeinsam: keine Verwaltung von 2FA und Geräten
            if !model.readOnly { TwoFactorCard(api: api).card(weight: 1.5) }

            SectionCard("Hilfe") {
                Muted("Anleitungen zu allen Funktionen deines EMS, vom Laden bis zur Zwei-Faktor-Anmeldung.")
                Button("Hilfe öffnen") { model.openHelp(nil) }
                    .buttonStyle(.bordered)
            }

            Grid14aCard(api: api).card(weight: 2)

            if let features = model.features, !features.features.isEmpty, api.role == "admin" || api.role == "installer" {
                FeaturesCard(api: api, features: features).card(weight: 3)
            }

            if watch.paired {
                WatchCard(api: api, installed: watch.installed) { Task { await sessions.reload() } }
            }

            if !model.readOnly { sessionsCard }

            // In der Demo gibt es keinen KI-Assistenten und damit nichts zu widerrufen
            #if AI_ASSISTANT
            if !model.readOnly { PrivacyCard().card(weight: 1.5) }
            #endif

            LegalCard().card(weight: 3)

            Button(role: .destructive) {
                confirmLogout = true
            } label: {
                Text(model.readOnly ? "Demo verlassen" : "Auf diesem Gerät abmelden").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(EmsColor.error)
            .frame(maxWidth: 420)
            .fullRow(maxWidth: nil)
        }
        .task {
            watch.start()
            await refresh()
        }
        .polling(health, every: 30)
        .alert("Abmelden?", isPresented: $confirmLogout) {
            Button("Abmelden", role: .destructive) { Task { await model.logout() } }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Die App vergisst die Anmeldung. Server und Benutzername bleiben vorausgefüllt.")
        }
        .alert("„\(revoke?.deviceName ?? "")“ abmelden?",
               isPresented: Binding(get: { revoke != nil }, set: { if !$0 { revoke = nil } }),
               presenting: revoke) { s in
            Button("Abmelden", role: .destructive) {
                model.run("„\(s.deviceName)“ abgemeldet", after: { Task { await sessions.reload() } }) {
                    _ = try await api.sendRaw("DELETE", "/api/v1/auth/me/app-sessions/" + EmsApi.pathEnc(s.id))
                }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: { _ in
            Text("Das Gerät muss sich danach neu anmelden.")
        }
        .alert("Alle anderen Geräte abmelden?", isPresented: $confirmOthers) {
            Button("Abmelden", role: .destructive) {
                model.run("Andere Geräte abgemeldet", after: { Task { await sessions.reload() } }) {
                    _ = try await api.sendRaw("POST", "/api/v1/auth/me/app-sessions/revoke-others")
                }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Diese App bleibt angemeldet. Alle anderen Browser und Apps müssen sich neu anmelden.")
        }
    }

    private var sessionsCard: some View {
        SectionCard("Angemeldete Geräte") {
            Muted("Abmelden wirkt sofort. Ein Passwortwechsel im EMS meldet alle ab.")
            if let e = sessions.error { ErrorNote(e) }
            let list = sessions.data ?? []
            if sessions.data?.isEmpty == true { Muted("Kein Gerät angemeldet.") }
            ForEach(list, id: \.id) { s in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(s.deviceName).fontWeight(.medium)
                        Muted(s.current ? "Dieses Gerät" : "zuletzt aktiv \(Fmt.dateTime(s.lastUsedAt))")
                    }
                    Spacer()
                    if !s.current {
                        Button("Abmelden") { revoke = s }
                    }
                }
                .padding(.top, 4)
            }
            if list.count > 1 && list.contains(where: \.current) {
                Button("Alle anderen abmelden") { confirmOthers = true }
                    .buttonStyle(.bordered)
            }
        }
    }

    #if AI_ASSISTANT
    private func loadConsent() async {
        if !model.readOnly { await model.assistant.reload() }
    }
    #endif

    private func refresh() async {
        async let a: Void = me.reload()
        async let b: Void = sessions.reload()
        async let c: Void = health.reload()
        async let d: Void = model.loadFeatures()
        #if AI_ASSISTANT
        async let e: Void = loadConsent()
        _ = await (a, b, c, d, e)
        #else
        _ = await (a, b, c, d)
        #endif
    }
}

/// Einstellungen → Funktionen aus dem Web: Integrationen und Bereiche ein-/ausschalten.
/// Zugangsdaten bleiben im EMS gespeichert, eingerichtet wird weiterhin im Web-Dashboard.
private struct FeaturesCard: View {
    @Environment(AppModel.self) private var model
    let api: EmsApi
    let features: Features
    @State private var busy: String?
    @State private var confirmOff: Feature?

    var body: some View {
        SectionCard("Funktionen") {
            Muted("Was dieses EMS nutzt. Abgeschaltetes verschwindet aus App und Dashboard, Zugangsdaten bleiben gespeichert.")
            ForEach(FeatureFlags.groups, id: \.0) { entry in
                let items = features.features.filter { $0.group == entry.0 && $0.id != AppModel.excludedFeature }
                if !items.isEmpty {
                    Text(entry.1).font(.subheadline.weight(.semibold)).padding(.top, 8)
                    ForEach(items, id: \.id) { f in
                        Toggle(isOn: Binding(get: { f.enabled }, set: { on in
                            if !on && f.id == FeatureFlags.eebus { confirmOff = f } else { toggle(f, on) }
                        })) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(f.label)
                                let note = [f.lockedReason, f.restartRequired ? "Greift nach einem Neustart." : nil].compactMap { $0 }
                                if !note.isEmpty { Muted(note.joined(separator: " ")) }
                            }
                        }
                        .tint(EmsColor.green)
                        .disabled(busy != nil || !FeatureFlags.canToggle(f, role: api.role))
                    }
                }
            }
        }
        .alert("EEBUS ausschalten?",
               isPresented: Binding(get: { confirmOff != nil }, set: { if !$0 { confirmOff = nil } }),
               presenting: confirmOff) { f in
            Button("Ausschalten", role: .destructive) { toggle(f, false) }
            Button("Abbrechen", role: .cancel) {}
        } message: { _ in
            Text("Die Steuerbox kann das EMS dann nicht mehr erreichen. Beim Netzbetreiber angemeldete Begrenzungen gelten trotzdem weiter.")
        }
    }

    private func toggle(_ f: Feature, _ enabled: Bool) {
        busy = f.id
        model.run(enabled ? "\(f.label) eingeschaltet" : "\(f.label) ausgeschaltet", after: { busy = nil }) {
            let updated: Features = try await api.send("PUT", "/api/v1/features/" + EmsApi.pathEnc(f.id),
                                                       body: FeatureToggle(enabled: enabled))
            model.features = updated
        }
    }
}
