import AuthenticationServices
import EMSCore
import SwiftUI

extension VehicleSoc.Kind {
    var color: Color? {
        switch self {
        case .current: return nil
        case .stale, .last: return EmsColor.amber
        case .unknown: return EmsColor.muted
        }
    }
}

/// Einstieg im Laden-Tab mit Ladestand je Fahrzeug.
struct VehiclesEntryCard: View {
    let vehicles: [Vehicle]
    let now: Date
    let onOpen: () -> Void

    var body: some View {
        SectionCard("Fahrzeuge", trailing: { Image(systemName: "car").foregroundStyle(EmsColor.muted) }) {
            ForEach(vehicles, id: \.id) { v in
                let soc = VehicleSoc.of(v, now: now)
                KeyValue(v.name, soc.label, color: soc.kind.color)
                if let live = v.live, VehicleAccess.login(live) != nil {
                    Text("Anmeldung beim Hersteller nötig").font(.subheadline).foregroundStyle(EmsColor.amber)
                }
            }
            Button(action: onOpen) {
                Text("Fahrzeuge öffnen").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
    }
}

/// Fahrzeuge: Ladestand, Zugang beim Hersteller und Mindestladestand. Angelegt und eingerichtet werden sie im Web-Dashboard.
struct VehiclesView: View {
    private let api: EmsApi
    @State private var loader: Loader<[Vehicle]>

    init(api: EmsApi) {
        self.api = api
        _loader = State(initialValue: Loader { try await api.loadVehicles().filter(\.enabled) })
    }

    var body: some View {
        Ticking { now in
            ScreenList(onRefresh: { await loader.reload() }) {
                FreshnessNote(freshness: loader.freshness(now: now), error: loader.error, now: now).fullRow(maxWidth: nil)
                if let vehicles = loader.data {
                    if vehicles.isEmpty { Muted("Keine Fahrzeuge angelegt.").fullRow() }
                    ForEach(vehicles, id: \.id) { v in
                        VehicleCard(api: api, v: v, now: now, onReload: { await loader.reload() },
                                    onChanged: { changed in loader.set((loader.data ?? []).map { $0.id == changed.id ? changed : $0 }) })
                            .card(weight: v.live == nil ? 1 : 1.5)
                    }
                    Muted("Fahrzeuge und Zugangsdaten der Hersteller richtest du im Web-Dashboard ein.").fullRow()
                } else if loader.error == nil {
                    Muted("Lade …").fullRow()
                }
            }
        }
        .navigationTitle("Fahrzeuge")
        .polling(loader, every: 30)
    }
}

private struct VehicleCard: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @Environment(\.webAuthenticationSession) private var webAuth
    let api: EmsApi
    let v: Vehicle
    let now: Date
    let onReload: () async -> Void
    let onChanged: (Vehicle) -> Void

    @State private var busy = false
    @State private var redirect = ""
    @State private var edited: MinSocDraft?

    private var canEdit: Bool { api.isAdmin && !model.readOnly }

    var body: some View {
        let soc = VehicleSoc.of(v, now: now)
        SectionCard(v.name) {
            KeyValue("Ladestand", soc.label, color: soc.kind.color)
            if let detail = soc.detail { Muted(detail) }
            if let note = soc.note { Muted(note) }
            if let facts = VehicleAccess.facts(v) { Muted(facts) }
            if let live = v.live {
                Divider()
                KeyValue("Zugang", live.providerLabel.nonBlank ?? VehicleAccess.brand(live))
                if let error = live.error {
                    if VehicleAccess.paused(live) { NoteBox(text: error, tint: EmsColor.amber) } else { ErrorNote(error) }
                }
                if let warning = live.keyWarning { NoteBox(text: warning, tint: EmsColor.amber) }
                if let login = VehicleAccess.login(live) {
                    if canEdit {
                        loginSection(login, live)
                    } else if !model.readOnly {
                        Muted("Beim Hersteller anmelden kann nur ein Admin.")
                    }
                }
                if VehicleAccess.canRefresh(live) && !model.readOnly {
                    Button("Jetzt abrufen", action: refresh).buttonStyle(.bordered).disabled(busy)
                }
            }
            Divider()
            minSoc
        }
    }

    // MARK: Anmeldung

    @ViewBuilder
    private func loginSection(_ login: VehicleAccess.Login, _ live: VehicleLive) -> some View {
        let brand = VehicleAccess.brand(live)
        switch login {
        case .start:
            Button("Bei \(brand) anmelden", action: start).buttonStyle(.borderedProminent).disabled(busy)
        case .code(let code, let url):
            KeyValue("Code", code)
            Muted("Öffne die Anmeldeseite, gib den Code ein und bestätige ihn. Tippe danach hier auf „Bestätigt“.")
            FlowLayout {
                if let url { Button("Anmeldeseite öffnen") { openURL(url) }.buttonStyle(.borderedProminent).disabled(busy) }
                Button("Bestätigt") { finish(nil) }.buttonStyle(.bordered).disabled(busy)
            }
        case .paste(let url, let scheme?):
            FlowLayout {
                Button("Bei \(brand) anmelden") { signIn(url, scheme: scheme) }.buttonStyle(.borderedProminent).disabled(busy)
                Button("Neu starten", action: start).buttonStyle(.bordered).disabled(busy)
            }
        case .paste(let url, nil):
            Muted("Nach der Anmeldung zeigt der Browser eine Fehlerseite. Kopiere sofort die Adresse aus der Adresszeile "
                + "und füge sie hier ein, sie gilt nur kurz.")
            Button("Anmeldeseite öffnen") { openURL(url) }.buttonStyle(.borderedProminent).disabled(busy)
            LabeledField(label: "Adresse nach der Anmeldung", text: $redirect, keyboard: .URL, enabled: !busy)
            FlowLayout {
                Button("Anmeldung abschließen") { finish(redirect) }
                    .buttonStyle(.borderedProminent)
                    .disabled(busy || redirect.trimmed.isEmpty)
                Button("Neu starten", action: start).buttonStyle(.bordered).disabled(busy)
            }
        }
    }

    private func start() {
        busy = true
        redirect = ""
        model.run(nil, after: { busy = false }) {
            let info = try await api.startVehicleLogin(v.id)
            await onReload()
            guard info.userCode == nil, let url = VehicleAccess.webURL(info.verificationUri) else { return }
            if !info.paste {
                openURL(url) // Der Browser leitet danach selbst ans EMS zurück
            } else if let scheme = VehicleAccess.callbackScheme(url) {
                try await capture(url, scheme: scheme)
            }
        }
    }

    private func signIn(_ url: URL, scheme: String) {
        busy = true
        model.run(nil, after: { busy = false }) { try await capture(url, scheme: scheme) }
    }

    /// Die Hersteller-Seite leitet an eine App-Adresse weiter. iOS gibt sie dieser App, der Anmeldecode geht direkt ans EMS.
    private func capture(_ url: URL, scheme: String) async throws {
        let target: URL
        do {
            target = try await webAuth.authenticate(using: url, callbackURLScheme: scheme)
        } catch let e as ASWebAuthenticationSessionError where e.code == .canceledLogin {
            return
        }
        onChanged(try await api.finishVehicleLogin(v.id, redirectUrl: target.absoluteString))
        model.notify("\(v.name): angemeldet")
    }

    private func finish(_ address: String?) {
        busy = true
        model.run("\(v.name): angemeldet", after: { busy = false }) {
            onChanged(try await api.finishVehicleLogin(v.id, redirectUrl: address))
            redirect = ""
        }
    }

    private func refresh() {
        busy = true
        model.run(nil, after: { busy = false }) {
            let fresh = try await api.refreshVehicle(v.id)
            onChanged(fresh)
            // Ein gescheiterter Abruf beim Hersteller steht in der Karte
            if fresh.live?.error == nil { model.notify("\(v.name): abgerufen") }
        }
    }

    // MARK: Mindestladestand

    @ViewBuilder
    private var minSoc: some View {
        let saved = MinSocDraft(v)
        let d = edited ?? saved
        if canEdit {
            PickerRow(label: "Mindestladestand", current: MinSocDraft.label(d.minSoc), options: MinSocDraft.options,
                      optionLabel: { MinSocDraft.label($0) }, enabled: !busy) { value in change { $0.minSoc = value } }
            Muted("Darunter lädt das EMS auch ohne PV-Überschuss.")
            if d.minSoc != nil || !d.valid {
                if let kwh = d.kwh {
                    LabeledField(label: "Ohne bekannten Ladestand laden (kWh, 0 = aus)",
                                 text: Binding(get: { kwh }, set: { text in change { $0.kwh = text } }),
                                 keyboard: .decimalPad, invalid: !d.valid, enabled: !busy)
                }
                if v.octopusDeviceId != nil {
                    SwitchRow(label: "Octopus: sofort per Boost laden", isOn: d.boost, enabled: !busy) { on in change { $0.boost = on } }
                }
            }
            if d != saved {
                HStack(spacing: 12) {
                    Spacer(minLength: 0)
                    Button("Verwerfen") { edited = nil }.disabled(busy)
                    Button("Speichern") { save(d) }.buttonStyle(.borderedProminent).disabled(busy || !d.valid)
                }
            }
        } else {
            KeyValue("Mindestladestand", MinSocDraft.label(saved.minSoc))
        }
        if let note = MinSocDraft.note(v) { Muted(note) }
    }

    private func change(_ f: (inout MinSocDraft) -> Void) {
        var d = edited ?? MinSocDraft(v)
        f(&d)
        edited = d
    }

    private func save(_ d: MinSocDraft) {
        busy = true
        model.run("\(v.name): gespeichert", after: { busy = false }) {
            onChanged(try await api.saveMinSoc(v.id, d))
            edited = nil
        }
    }
}
