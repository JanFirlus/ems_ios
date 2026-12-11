import EMSCore
import SwiftUI
import UIKit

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

/// App-Zustand (wie AppViewModel in MainActivity.kt): API-Client mit Schlüsselbund-Sitzung,
/// Grund der letzten Abmeldung, eingeschaltete Funktionen, Demo-Hinweis und Kurzmeldungen.
@MainActor
@Observable
final class AppModel {
    let store: SessionStore
    let api: EmsApi
    private(set) var loggedIn: Bool
    /// Hinweis auf dem Login, warum die App abgemeldet wurde.
    private(set) var logoutReason: String?
    /// Eingeschaltete Funktionen (GET /api/v1/features), nil = unbekannt -> alles zeigen.
    var features: Features?
    /// Bereich Heizung eingerichtet (GET /api/v1/heating/configured), nil = unbekannt -> Tab zeigen.
    private(set) var heatingConfigured: Bool?
    /// Chatverlauf überlebt Tab-Wechsel, nicht aber das Abmelden.
    var chat = ChatState()
    /// Offene Hilfe (Kontext = Bereich, aus dem "?" gedrückt wurde).
    var help: HelpRequest?
    /// Demo-Server (GET /api/v1/demo), nil = unbekannt oder kein Demo-Server.
    private(set) var demoInfo: DemoInfo?
    /// Kurzmeldung unten (wie Snackbar), verschwindet von selbst.
    var toast: String?
    /// Offene Rückfrage der Ladefreigabe.
    var release: ReleaseUi?
    /// Zählt erfolgreiche Freigaben – der Laden-Tab lädt dann sofort neu.
    var releaseTick = 0
    let demo: Demo.Access?

    init(store: SessionStore = KeychainSessionStore()) {
        self.store = store
        demo = Demo.configured()
        loggedIn = store.refreshToken != nil && store.serverUrl != nil
        let relay = LogoutRelay()
        api = EmsApi(store: store, onLoggedOut: { relay.fire() })
        relay.model = self
    }

    func notify(_ text: String) { toast = text }

    func onLoggedIn() {
        logoutReason = nil
        loggedIn = true
    }

    /// Der Server hat die Anmeldung abgelehnt (abgelaufen oder widerrufen).
    func markLoggedOut() {
        guard loggedIn else { return }
        resetSessionState()
        logoutReason = "Anmeldung abgelaufen oder in den EMS-Einstellungen widerrufen. Bitte neu anmelden."
        loggedIn = false
    }

    func logout() async {
        await api.logout()
        resetSessionState()
        logoutReason = nil
        loggedIn = false
    }

    private func resetSessionState() {
        features = nil
        demoInfo = nil
        release = nil
        heatingConfigured = nil
        chat = ChatState()
        help = nil
    }

    func loadFeatures() async {
        do {
            features = try await api.get("/api/v1/features", as: Features.self)
        } catch let e as ApiException where e.code == 404 {
            features = nil // älteres EMS: alles zeigen
        } catch {
            // offline: letzten Stand behalten
        }
    }

    func loadHeatingConfigured() async {
        do {
            heatingConfigured = try await api.get("/api/v1/heating/configured", as: HeatingConfigured.self).configured
        } catch let e as ApiException where e.code == 404 {
            heatingConfigured = false
        } catch {
            // offline: letzten Stand behalten
        }
    }

    func openHelp(_ context: String?) { help = HelpRequest(context: context) }

    func loadDemo() async {
        if let info = try? await api.get("/api/v1/demo", as: DemoInfo.self) {
            demoInfo = info.demo ? info : nil
        }
    }
}

/// Reicht "Sitzung abgelaufen" vom API-Client an das Modell weiter.
final class LogoutRelay: @unchecked Sendable {
    weak var model: AppModel?

    func fire() {
        Task { @MainActor [weak self] in self?.model?.markLoggedOut() }
    }
}

enum AppTab: Hashable {
    case overview, charging, heating, devices, assistant, account
}

struct HelpRequest: Identifiable {
    let id = UUID()
    let context: String?
}

struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Group {
            if model.loggedIn {
                MainView()
            } else {
                LoginView()
            }
        }
        .overlay(alignment: .bottom) { ToastView() }
    }
}

struct MainView: View {
    @Environment(AppModel.self) private var model
    @State private var tab = AppTab.overview

    private var showHeating: Bool {
        FeatureFlags.isOn(model.features, FeatureFlags.heating) && model.heatingConfigured != false
    }

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack {
                OverviewView(api: model.api, onOpenCharging: { tab = .charging })
                    .navigationTitle("Übersicht")
                    .toolbar { HelpButton(context: HelpContext.overview) }
            }
            .tabItem { Label("Übersicht", systemImage: "house") }
            .tag(AppTab.overview)

            NavigationStack {
                ChargingView(api: model.api)
                    .navigationTitle("Ladeplanung")
                    .toolbar { HelpButton(context: HelpContext.charging) }
            }
            .tabItem { Label("Laden", systemImage: "ev.charger") }
            .tag(AppTab.charging)

            if showHeating {
                NavigationStack {
                    HeatingView(api: model.api)
                        .navigationTitle("Heizung")
                        .toolbar { HelpButton(context: HelpContext.heating) }
                }
                .tabItem { Label("Heizung", systemImage: "thermometer.medium") }
                .tag(AppTab.heating)
            }

            NavigationStack {
                DevicesView(api: model.api)
                    .navigationTitle("Geräte")
                    .toolbar { HelpButton(context: HelpContext.devices) }
            }
            .tabItem { Label("Geräte", systemImage: "square.grid.2x2") }
            .tag(AppTab.devices)

            if FeatureFlags.isOn(model.features, FeatureFlags.assistant) {
                NavigationStack {
                    AssistantView(api: model.api)
                        .navigationTitle("Assistent")
                        .toolbar { HelpButton(context: HelpContext.assistant) }
                }
                .tabItem { Label("KI", systemImage: "bubble.left.and.bubble.right") }
                .tag(AppTab.assistant)
            }

            NavigationStack {
                AccountView(api: model.api)
                    .navigationTitle("Konto")
                    .toolbar { HelpButton(context: HelpContext.account) }
            }
            .tabItem { Label("Konto", systemImage: "person.crop.circle") }
            .tag(AppTab.account)
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if let info = model.demoInfo { DemoBanner(info: info) }
        }
        .sheet(isPresented: Binding(get: { model.release != nil }, set: { if !$0 { model.dismissRelease() } })) {
            if let ui = model.release { ReleaseSheet(ui: ui) }
        }
        .sheet(item: Binding(get: { model.help }, set: { model.help = $0 })) { request in
            HelpView(api: model.api, context: request.context)
        }
        .onChange(of: showHeating) { _, shown in if !shown && tab == .heating { tab = .overview } }
        .onChange(of: FeatureFlags.isOn(model.features, FeatureFlags.assistant)) { _, on in
            if !on && tab == .assistant { tab = .overview }
        }
        .task {
            await model.loadFeatures()
            await model.loadHeatingConfigured()
            await model.loadDemo()
        }
    }
}

/// Hinweis oben, solange die App mit einem Demo-Server verbunden ist (wie der Balken im Web).
struct DemoBanner: View {
    let info: DemoInfo

    var body: some View {
        let hours = info.resetHours.flatMap { $0 > 0 ? $0 : nil }
        let text = "Demo-Anlage: alle Geräte simuliert. Änderungen sehen alle Tester"
            + (hours.map { ", Reset alle \($0) h." } ?? ".")
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(Brand.petrol)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Brand.gold)
    }
}

struct ToastView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let text = model.toast {
            Text(text)
                .font(.subheadline)
                .foregroundStyle(Color.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color.black.opacity(0.85), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .padding(.horizontal, 16)
                .padding(.bottom, 64)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .onTapGesture { model.toast = nil }
                .task(id: text) {
                    try? await Task.sleep(nanoseconds: 4_000_000_000)
                    if model.toast == text { withAnimation { model.toast = nil } }
                }
        }
    }
}
