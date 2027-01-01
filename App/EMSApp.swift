import EMSCore
import SwiftUI
import UIKit

@main
struct EMSApp: App {
    @State private var model = AppModel()

    #if DEBUG
    /// Oberflächentests ohne Bewegung: XCUITest wartet vor jedem Schritt bis zu 60 Sekunden auf das Ende laufender Animationen.
    static let still = ProcessInfo.processInfo.arguments.contains("-EMSStill")

    init() {
        if Self.still { UIView.setAnimationsEnabled(false) }
    }
    #else
    static let still = false
    #endif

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
    /// KI-Assistent mit Zustimmung und Gespräch: überlebt Tab-Wechsel, nicht aber das Abmelden.
    #if AI_ASSISTANT
    private(set) var assistant: AssistantChat
    #endif
    /// Offene Hilfe (Kontext = Bereich, aus dem "?" gedrückt wurde).
    var help: HelpRequest?
    /// Offener Rechtstext, auch ohne Anmeldung.
    var legal: LegalDoc?
    /// Demo-Server (GET /api/v1/demo), nil = unbekannt oder kein Demo-Server.
    private(set) var demoInfo: DemoInfo?
    /// Kurzmeldung unten (wie Snackbar), verschwindet von selbst.
    var toast: String?
    /// Offene Rückfrage der Ladefreigabe.
    var release: ReleaseUi?
    /// Zählt erfolgreiche Freigaben – der Laden-Tab lädt dann sofort neu.
    var releaseTick = 0
    let demo: Demo.Access?

    /// Angemeldet an der mitgelieferten Demo: alles ansehen, nichts ändern.
    var readOnly: Bool { loggedIn && demo != nil && store.serverUrl == demo?.url }

    /// Funktion des EMS, die diese App nicht enthält: weder als Schalter noch in der Hilfe zeigen.
    #if AI_ASSISTANT
    static let excludedFeature: String? = nil
    #else
    static let excludedFeature: String? = FeatureFlags.assistant
    #endif

    init(store base: SessionStore = KeychainSessionStore()) {
        let demo = Demo.configured()
        let store = DemoAwareStore(base, demoUrl: demo?.url)
        self.store = store
        self.demo = demo
        loggedIn = store.refreshToken != nil && store.serverUrl != nil
        let relay = LogoutRelay()
        api = EmsApi(store: store, transport: DemoReadOnlyTransport(base: URLSessionTransport(), demoUrl: demo?.url),
                     onLoggedOut: { relay.fire() })
        #if AI_ASSISTANT
        assistant = AssistantChat(api: api)
        #endif
        relay.model = self
        syncWidgets()
    }

    /// Anmeldung für die Widgets, bei jeder Änderung aufrufen.
    private func syncWidgets() {
        PhoneWidgets.sync(store, demo: demo != nil && store.serverUrl == demo?.url)
    }

    func notify(_ text: String) { toast = text }

    func onLoggedIn() {
        logoutReason = nil
        loggedIn = true
        syncWidgets()
    }

    /// Der Server hat die Anmeldung abgelehnt (abgelaufen oder widerrufen).
    func markLoggedOut() {
        guard loggedIn else { return }
        resetSessionState()
        syncWidgets()
        logoutReason = "Anmeldung abgelaufen oder in den EMS-Einstellungen widerrufen. Bitte neu anmelden."
        loggedIn = false
    }

    func logout() async {
        PhoneWidgets.clear()
        await api.logout()
        resetSessionState()
        syncWidgets()
        logoutReason = nil
        loggedIn = false
    }

    private func resetSessionState() {
        features = nil
        demoInfo = nil
        release = nil
        heatingConfigured = nil
        #if AI_ASSISTANT
        assistant.discardConversation()
        assistant = AssistantChat(api: api)
        #endif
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
    case overview, charging, heating, devices, account
    #if AI_ASSISTANT
    case assistant
    #endif
}

struct HelpRequest: Identifiable {
    let id = UUID()
    let context: String?
}

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if model.loggedIn {
                MainView()
            } else {
                LoginView()
            }
        }
        .overlay(alignment: .bottom) { ToastView() }
        // Was in der App geschaltet wurde, soll danach auch auf dem Home-Bildschirm stehen
        .onChange(of: scenePhase) { _, phase in if phase == .background { PhoneWidgets.reload() } }
        .sheet(item: Binding(get: { model.legal }, set: { model.legal = $0 })) { LegalView(doc: $0) }
    }
}

/// Alle Bereiche in einer TabView. In breiten Fenstern tritt statt der Tab-Leiste die Seitenleiste daneben;
/// die TabView selbst bleibt dieselbe, deshalb überstehen Bereich, Navigation und Eingaben jede Größenänderung.
struct MainView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var tab = AppTab.overview
    /// Mit Tableiste unter „Mehr“ geöffneter Bereich. SwiftUI meldet ihn nicht über [tab].
    @State private var overflowTab: AppTab?
    @State private var sidebarShown = false
    // Getrennt gemerkt: in mittleren Fenstern (iPad hochkant) ist die schmale Leiste der Standard.
    @SceneStorage("sidebar.expanded.wide") private var expandedWide = true
    @SceneStorage("sidebar.expanded.medium") private var expandedMedium = false

    private var showHeating: Bool {
        FeatureFlags.isOn(model.features, FeatureFlags.heating) && model.heatingConfigured != false
    }

    #if AI_ASSISTANT
    /// In der Demo gibt es keine Anfragen an einen KI-Anbieter.
    private var showAssistant: Bool {
        FeatureFlags.isOn(model.features, FeatureFlags.assistant) && !model.readOnly
    }
    #endif

    private var tabs: [AppTab] {
        var list: [AppTab] = [.overview, .charging]
        if showHeating { list.append(.heating) }
        list.append(.devices)
        #if AI_ASSISTANT
        if showAssistant { list.append(.assistant) }
        #endif
        return list + [.account]
    }

    var body: some View {
        // Hinweis über allem statt als Einzug der TabView, sonst liegt er auf der Navigationsleiste
        VStack(spacing: 0) {
            if model.readOnly || model.demoInfo != nil { DemoBanner(readOnly: model.readOnly) }
            navigation
        }
        .background(EmsColor.background.ignoresSafeArea())
        .sheet(isPresented: Binding(get: { model.release != nil }, set: { if !$0 { model.dismissRelease() } })) {
            if let ui = model.release { ReleaseSheet(ui: ui) }
        }
        .onOpenURL { url in
            switch WidgetLink(url) {
            case .overview?: tab = .overview
            case .charging?: tab = .charging
            case nil: break
            }
        }
        .sheet(item: Binding(get: { model.help }, set: { model.help = $0 })) { request in
            HelpView(api: model.api, context: request.context)
        }
        .onChange(of: showHeating) { _, shown in if !shown && tab == .heating { tab = .overview } }
        #if AI_ASSISTANT
        .onChange(of: showAssistant) { _, on in if !on && tab == .assistant { tab = .overview } }
        #endif
        .task {
            await model.loadFeatures()
            await model.loadHeatingConfigured()
            await model.loadDemo()
        }
    }

    private var navigation: some View {
        GeometryReader { geo in
            let sidebar = sizeClass == .regular && geo.size.width >= Adaptive.sidebarWidth
            let wide = geo.size.width >= Adaptive.sidebarExpandedWidth
            HStack(spacing: 0) {
                if sidebar {
                    Sidebar(tabs: tabs, selection: $tab, expanded: wide ? $expandedWide : $expandedMedium)
                }
                content(tabBar: !sidebar)
            }
            .onChange(of: sidebar, initial: true) { _, shown in
                sidebarShown = shown
                if shown { openOverflowTab() } else { restoreOverflowTab() }
            }
        }
    }

    /// Mit Tableiste liegen ab sechs Bereichen die letzten unter „Mehr“.
    private func isOverflow(_ item: AppTab) -> Bool {
        tabs.count > 5 && (tabs.firstIndex(of: item) ?? 0) >= 4
    }

    private func pageAppeared(_ item: AppTab) {
        if isOverflow(item) {
            overflowTab = item
        } else {
            // Beim Umbau zur Seitenleiste zeigt iOS kurz den Bereich aus [tab]: das ist keine Auswahl des Nutzers
            Task {
                try? await Task.sleep(for: .milliseconds(600))
                if !sidebarShown && tab == item && !isOverflow(tab) { overflowTab = nil }
            }
        }
    }

    /// Fenster wird breit: den unter „Mehr“ geöffneten Bereich auch in der Seitenleiste zeigen.
    private func openOverflowTab() {
        if let item = overflowTab, tabs.contains(item) { tab = item }
    }

    /// Fenster wird schmal: iOS zeigt sonst die Mehr-Liste, obwohl [tab] unverändert ist. Nach dem Umbau neu wählen.
    private func restoreOverflowTab() {
        let current = tab
        overflowTab = isOverflow(current) ? current : nil
        guard isOverflow(current) else { return }
        Task {
            try? await Task.sleep(for: .milliseconds(350))
            guard tab == current, !sidebarShown else { return }
            tab = .overview
            try? await Task.sleep(for: .milliseconds(50))
            tab = current
        }
    }

    private func content(tabBar: Bool) -> some View {
        TabView(selection: $tab) {
            page(.overview, title: "Übersicht", help: HelpContext.overview, tabBar: tabBar) {
                OverviewView(api: model.api, onOpenCharging: { tab = .charging })
            }
            page(.charging, title: "Ladeplanung", help: HelpContext.charging, tabBar: tabBar) {
                ChargingView(api: model.api)
            }
            if showHeating {
                page(.heating, title: "Heizung", help: HelpContext.heating, tabBar: tabBar) {
                    HeatingView(api: model.api)
                }
            }
            page(.devices, title: "Geräte", help: HelpContext.devices, tabBar: tabBar) {
                DevicesView(api: model.api)
            }
            #if AI_ASSISTANT
            if showAssistant {
                page(.assistant, title: "Assistent", help: HelpContext.assistant, tabBar: tabBar) {
                    AssistantView()
                }
            }
            #endif
            page(.account, title: "Konto", help: HelpContext.account, tabBar: tabBar) {
                AccountView(api: model.api)
            }
        }
    }

    private func page<Content: View>(_ item: AppTab, title: String, help: String, tabBar: Bool,
                                     @ViewBuilder content: () -> Content) -> some View {
        NavigationStack {
            content()
                .navigationTitle(title)
                .toolbar { HelpButton(context: help) }
        }
        .onAppear { pageAppeared(item) }
        .toolbar(tabBar ? .automatic : .hidden, for: .tabBar)
        .tabItem { Label(item.title, systemImage: item.icon) }
        .tag(item)
    }
}

/// Hinweis oben, solange Demo-Daten zu sehen sind. In der mitgelieferten Demo steht er immer da, auch wenn der
/// Server selbst nichts dazu meldet.
struct DemoBanner: View {
    static let readOnlyText = "Demo – nur Ansicht, keine Steuerung oder Konfigurationsänderung"
    let readOnly: Bool

    var body: some View {
        // Eigener Server im Simulationsmodus: dort darf je nach Rolle gesteuert werden
        let text = readOnly ? Self.readOnlyText : "Demo-Server: alle Geräte simuliert"
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(Brand.petrol)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Brand.gold.ignoresSafeArea())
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
                .frame(maxWidth: 520)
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
