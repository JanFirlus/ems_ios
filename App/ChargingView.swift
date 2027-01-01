import EMSCore
import SwiftUI
import UIKit

/// Entwurf eines Ladepunkts samt der Konfiguration, auf der er beruht.
struct CpDraft: Equatable {
    let base: ChargePointConfig
    let value: ChargePointConfig
}

/// Laden-Tab (wie ChargingScreen.kt): Ladepunkte, Hausanschluss, Vorrang, Hausakku,
/// Abfahrtszeiten und Octopus-Geräte.
struct ChargingView: View {
    @Environment(AppModel.self) private var model
    private let api: EmsApi

    @State private var charging: Loader<ChargingOverview?>
    @State private var cars: Loader<[Vehicle]>
    @State private var octopus: Loader<OctopusSnapshot>
    @State private var lm: Loader<LoadManagementStatus>
    @State private var departures: Loader<DeparturesOverview?>
    @State private var billing: Loader<BillingSettings?>

    // Auf Bildschirmebene, damit Entwürfe Polls und Speichern anderer Karten überstehen.
    @State private var drafts: [String: CpDraft] = [:]
    /// Ladestand und Grenzen je Wallbox, hinfällig sobald ein anderer Ladevorgang läuft
    @State private var sessionDrafts: [String: ChargeSessionDraft] = [:]
    @State private var sessionOpen: [String: Bool] = [:]
    @State private var open: Set<String> = []
    @State private var cancelErrors: [String: String] = [:]
    @State private var cancelling: Set<String> = []
    @State private var savedTicks: [String: String?] = [:]
    @State private var gridDraft: GridDraft?
    @State private var showDepartures = false
    @State private var showBilling = false
    @State private var showVehicles = false

    init(api: EmsApi) {
        self.api = api
        _charging = State(initialValue: Loader { try await api.loadChargingOverview() })
        _cars = State(initialValue: Loader { try await api.loadVehicles().filter(\.enabled) })
        _octopus = State(initialValue: Loader { try await api.loadOctopusSnapshot() })
        _lm = State(initialValue: Loader { try await api.get("/api/v1/loadmanagement/status", as: LoadManagementStatus.self) })
        // Abfahrtszeiten (Modul im EMS schaltbar); nil = aus oder älteres EMS
        _departures = State(initialValue: Loader { (try? await api.loadDepartures()) ?? nil })
        _billing = State(initialValue: Loader { (try? await api.loadBillingSettings()) ?? nil })
    }

    var body: some View {
        Ticking { now in content(now: now) }
            .polling(charging, every: 10)
            .polling(cars, every: 60)
            .polling(octopus, every: 60)
            .polling(lm, every: 15)
            .polling(departures, every: 60)
            .polling(billing, every: 300)
            .onChange(of: model.releaseTick) { _, _ in Task { await charging.reload() } }
            .navigationDestination(isPresented: $showDepartures) {
                DeparturesView(api: api)
            }
            .navigationDestination(isPresented: $showBilling) {
                if let settings = billingSettings { BillingView(api: api, settings: settings) }
            }
            .navigationDestination(isPresented: $showVehicles) {
                VehiclesView(api: api)
            }
            .onChange(of: showVehicles) { _, shown in
                if !shown { Task { await cars.reload() } }
            }
            .onChange(of: showDepartures) { _, shown in
                if !shown { Task { await departures.reload() } }
            }
    }

    private var billingSettings: BillingSettings? {
        (billing.data ?? nil).flatMap { $0.enabled ? $0 : nil }
    }

    private func binding(_ key: String) -> Binding<Bool> {
        Binding(get: { open.contains(key) }, set: { if $0 { open.insert(key) } else { open.remove(key) } })
    }

    @ViewBuilder
    private func content(now: Date) -> some View {
        let admin = api.isAdmin
        let overview = charging.data ?? nil
        let ageS = overview.flatMap { ChargeStates.telemetryAgeS($0, receivedAt: charging.receivedAt) }
        let freshness = charging.freshness(ageS: ageS, now: now)
        let liveAge = freshness.phase == .connectionLost ? ageS : (freshness.ageNowS(now: now) ?? ageS)
        let vehicles = octopus.data?.devices?.devices ?? []
        let windows = octopus.data.map { OctopusWindows.of($0.status, $0.devices) }

        ScreenList(onRefresh: refreshAll) {
            if !admin && !model.readOnly {
                Muted("Pausieren und Freigeben darfst du. Lademodus und Einstellungen ändern nur Admins.").fullRow()
            }
            FreshnessNote(freshness: freshness, error: charging.error, showFresh: overview != nil, now: now)
                .fullRow(maxWidth: nil)

            if let overview {
                if overview.points.isEmpty {
                    Muted("Keine Wallbox angelegt. Wallboxen richtest du im Web-Dashboard ein.").fullRow()
                }
                ForEach(overview.points, id: \.wallboxId) { p in
                    pointCard(p, overview: overview, admin: admin, vehicles: vehicles, liveAge: liveAge)
                        .card(weight: 3)
                }
                GridLimitCard(api: api, grid: overview.grid, admin: admin,
                              draft: gridDraft.flatMap { $0.base == overview.grid.config ? $0 : nil } ?? GridDraft(overview.grid.config),
                              expanded: binding("grid"),
                              onDraft: { gridDraft = $0 },
                              onSaved: { gridDraft = nil; charging.set($0) },
                              onFailed: { Task { await charging.reload() } })
                    .card(weight: 1.2)
                if let pp = overview.planPriority {
                    PlanPriorityCard(api: api, pp: pp, overview: overview, admin: admin, expanded: binding("plan_priority"),
                                     onSaved: { charging.set($0) })
                }
                if let b = overview.battery {
                    BatterySupportCard(api: api, b: b, admin: admin, expanded: binding("battery"),
                                       onSaved: { charging.set($0) })
                }
            } else if charging.error == nil {
                Muted(charging.loading || charging.receivedAt == nil
                      ? "Lade …" : "Dieses EMS kennt noch keine Ladepunkte. Bitte ems-stack aktualisieren.").fullRow()
            }

            if let list = cars.data, !list.isEmpty {
                VehiclesEntryCard(vehicles: list, now: now, onOpen: { showVehicles = true })
            }
            if let dep = departures.data ?? nil {
                DeparturesEntryCard(data: dep, onOpen: { showDepartures = true })
            }
            if let settings = billingSettings {
                BillingEntryCard(settings: settings, onOpen: { showBilling = true })
            }

            if let e = octopus.data?.devicesError {
                Muted("Octopus-Ladefenster nicht abrufbar: \(e)").fullRow()
            } else if let degraded = windows?.planValue?.degraded {
                Muted("Octopus: \(degraded)").fullRow()
            } else if octopus.data?.devices?.devicesStale == true {
                Muted("Octopus-Gerätedaten sind nicht aktuell (letzter Abruf fehlgeschlagen).").fullRow()
            }
            if octopus.data != nil, octopus.error != nil {
                FreshnessNote(freshness: octopus.freshness(now: now), error: octopus.error, now: now).fullRow(maxWidth: nil)
            }
            ForEach(vehicles, id: \.id) { dev in
                OctopusDeviceCard(
                    api: api, dev: dev, admin: admin,
                    plan: ChargeView.plan(dev.id, octopus.data?.status, octopus.data?.devices),
                    chargingW: overview.flatMap { ChargeView.chargingPowerFor(dev.id, $0.points, ageS: liveAge, lm: lm.data) },
                    expanded: binding("oct-" + dev.id),
                    onChanged: { Task { await octopus.reload() } }
                )
            }
            if octopus.data == nil, let e = octopus.error {
                Muted("Octopus: \(e)").fullRow()
            }
        }
    }

    private func pointCard(_ p: ChargePoint, overview: ChargingOverview, admin: Bool, vehicles: [OctopusDevice],
                           liveAge: Double?) -> some View {
        var base = p.config
        base.priority = p.priority
        // Entwurf verwerfen, wenn sich die gespeicherte Konfiguration geändert hat
        let draft = drafts[p.wallboxId].flatMap { $0.base == base ? $0.value : nil } ?? base
        let octopusId = ChargeView.effectiveOctopusId(p)
        let plan = ChargeView.pointPlan(p, octopus: octopus.data, octopusError: octopus.error)
        let showPlan = plan != nil
            && (octopusId != nil || overview.modes.first(where: { $0.id == p.config.mode })?.needsOctopus == true)
        let windowActive = plan?.kind == .active
        let id = p.wallboxId
        let session = ChargeSession.info(p)
        let sessionId = p.vehicle?.sessionId
        return ChargePointCard(
            api: api, p: p, modes: overview.modes, vehicles: vehicles, cars: cars.data ?? [],
            plan: showPlan ? plan : nil,
            admin: admin,
            live: ChargeStates.of(p, ageS: liveAge, windowActive: windowActive, lm: lm.data),
            pending: ChargeStates.pending(p, overviewUpdatedAt: overview.updatedAt, savedAtTick: savedTicks[id] ?? nil,
                                          saved: savedTicks.keys.contains(id)),
            draft: draft,
            dirty: draft != base,
            session: session,
            sessionDraft: sessionDrafts[id].flatMap { $0.sessionId == sessionId ? $0 : nil } ?? ChargeSessionDraft(p),
            sessionOpen: Binding(get: { sessionOpen[id] ?? (session.map(ChargeSession.asksForSoc) ?? false) },
                                 set: { sessionOpen[id] = $0 }),
            cancelError: p.vehicle?.pending != nil ? cancelErrors[id] : nil,
            cancelling: cancelling.contains(id),
            detailsOpen: binding("details-" + id),
            settingsOpen: binding("settings-" + id),
            onDraft: { drafts[id] = CpDraft(base: base, value: $0) },
            onDiscard: { drafts[id] = nil },
            onSessionDraft: { sessionDrafts[id] = $0 },
            onSessionSaved: { resp in
                sessionDrafts[id] = nil
                sessionOpen[id] = nil
                charging.set(resp)
                Task { await cars.reload() } // Ladestand des Fahrzeugs
            },
            onRelease: { vehicleId in model.releaseVehicle(vehicleId, wallboxId: id) },
            onCancelRelease: { cancelRelease(id) },
            onSaved: { resp in
                drafts[id] = nil
                savedTicks[id] = .some(resp.updatedAt)
                charging.set(resp) // ältere, noch laufende Polls werden verworfen
            },
            onFailed: { Task { await charging.reload() } },
            onOverview: { charging.set($0) } // Pause: Entwurf des Lademodus bleibt
        )
    }

    private func cancelRelease(_ id: String) {
        cancelling.insert(id)
        cancelErrors[id] = nil
        Task {
            switch await api.cancelRelease(wallboxId: id) {
            case .done(let message):
                model.notify(message)
                await charging.reload()
            case .failed(let message):
                // Status bleibt stehen, Fehler bleibt sichtbar
                cancelErrors[id] = message
            }
            cancelling.remove(id)
        }
    }

    private func refreshAll() async {
        async let a: Void = charging.reload()
        async let b: Void = octopus.reload()
        async let c: Void = lm.reload()
        async let d: Void = departures.reload()
        async let e: Void = billing.reload()
        async let f: Void = cars.reload()
        _ = await (a, b, c, d, e, f)
    }
}

// MARK: - Ladepunkt

/// Ladepunkt: oben, was passiert und warum, darunter die Aktionen. Rechenwege, Ladefenster und
/// Abfahrtsplanung unter "Details", Einstellungen unter "Erweitert".
struct ChargePointCard: View {
    @Environment(AppModel.self) private var model
    let api: EmsApi
    let p: ChargePoint
    let modes: [ChargeModeOption]
    let vehicles: [OctopusDevice]
    let cars: [Vehicle]
    let plan: ChargeView.Plan?
    let admin: Bool
    let live: ChargeState
    let pending: Bool
    let draft: ChargePointConfig
    let dirty: Bool
    let session: ChargeSessionInfo?
    let sessionDraft: ChargeSessionDraft
    @Binding var sessionOpen: Bool
    let cancelError: String?
    let cancelling: Bool
    @Binding var detailsOpen: Bool
    @Binding var settingsOpen: Bool
    let onDraft: (ChargePointConfig) -> Void
    let onDiscard: () -> Void
    let onSessionDraft: (ChargeSessionDraft) -> Void
    let onSessionSaved: (ChargingOverview) -> Void
    let onRelease: (String) -> Void
    let onCancelRelease: () -> Void
    let onSaved: (ChargingOverview) -> Void
    let onFailed: () -> Void
    let onOverview: (ChargingOverview) -> Void

    @State private var busy = false

    private var editable: Bool { admin && !busy }
    private var online: Bool { p.status.online != false }
    private func modeLabel(_ id: String) -> String { modes.first { $0.id == id }?.label ?? id }
    private var needsOctopus: Bool { modes.first { $0.id == draft.mode }?.needsOctopus == true }

    var body: some View {
        let summary = ChargeSummary.of(p, live: live, plan: plan, modes: modes, fmtPower: { Fmt.power($0) })
        let v = p.vehicle
        SectionCard(p.name, trailing: { StatusDot(ok: p.status.online) }) {
            // 1. Was passiert und warum
            Text(ChargeStates.text(live))
                .font(.headline)
                .foregroundStyle(live.kind.color ?? EmsColor.onBackground)
            if let detail = live.detail, live.kind != .paused, summary.warning == nil { Muted(detail) }
            if let text = summary.vehicle {
                let doubtful = summary.vehicleKind == .pending || summary.vehicleKind == .unknown
                Text(text).fontWeight(.medium).foregroundStyle(doubtful ? EmsColor.amber : EmsColor.onBackground)
            }
            // Auto steckt schon und ist erkannt, Freigabe läuft noch: zusätzlich zeigen
            if let pend = v?.pending, summary.vehicleKind != .pending { Muted(VehicleRelease.pendingLine(pend)) }
            if let why = summary.why { Text(why).font(.subheadline).foregroundStyle(summary.whyKind.color) }
            if let source = summary.source { Muted(source) }

            // 2. Probleme, die jemand sehen oder lösen muss
            if let w = summary.warning { ErrorNote(w) }
            if let e = p.status.lastError { ErrorNote(e) }
            if let e = v?.pending?.error { ErrorNote(e) }
            if let e = v?.error { ErrorNote("Freigabe fehlgeschlagen: \(e)") }
            if let e = cancelError { ErrorNote("Zurücknehmen fehlgeschlagen: \(e)") }
            if let check = v?.check, check.state == "doubt", v?.vehicleId != nil {
                if let text = check.text { Text("Zuordnung zweifelhaft: \(text)").foregroundStyle(EmsColor.amber) }
                if admin, let suspect = check.suspectId {
                    Button("Auf \(check.suspectName ?? "anderes Fahrzeug") ändern") { correct(suspect) }
                        .buttonStyle(.bordered)
                        .disabled(busy)
                }
            }
            if let pe = v?.pendingElsewhere {
                ErrorNote("Freigabe für \(pe.vehicleName ?? "?") wartet an \(pe.wallboxName ?? "anderer Wallbox"), angesteckt wurde aber hier.")
                if !model.readOnly {
                    Button("Hierher übernehmen") { onRelease(pe.vehicleId) }
                        .buttonStyle(.bordered)
                        .disabled(busy)
                }
            }
            if pending {
                AmberBox {
                    Text("Gespeichert: \(modeLabel(p.config.mode)) · \(p.config.minAmps)–\(p.config.maxAmps) A")
                        .fontWeight(.medium)
                    Muted("Wird mit dem nächsten Regeldurchlauf wirksam (alle 10 s).")
                }
            }

            // 3. Aktionen: Modus, Pause, Fahrzeug
            if model.readOnly { KeyValue("Lademodus", modeLabel(p.config.mode)) } else { actions }

            // Moduswechsel: Hinweis, ggf. Octopus-Gerät und Speichern direkt hier
            if dirty {
                if draft.mode != p.config.mode, let hint = ChargeModes.hint(modes, draft.mode) { Muted(hint) }
                if needsOctopus && draft.octopusDeviceId == nil {
                    octopusPicker
                    Muted("Für diesen Modus ein Gerät beim Stromanbieter wählen.")
                }
                if admin {
                    HStack(spacing: 12) {
                        Text("Ungespeicherte Änderungen").font(.caption).foregroundStyle(EmsColor.amber)
                        Spacer(minLength: 0)
                        Button("Verwerfen", action: onDiscard).disabled(busy)
                        Button("Speichern", action: save)
                            .buttonStyle(.borderedProminent)
                            .disabled(!editable || (needsOctopus && draft.octopusDeviceId == nil))
                    }
                }
            }

            if let session {
                Divider()
                sessionSection(session)
            }

            // 4. Details: woher die Begründung kommt
            Divider()
            ExpandRow(title: "Details", summary: detailTopics, expanded: $detailsOpen)
            if detailsOpen {
                ChargePointDetails(p: p, modes: modes, live: live, plan: plan, summary: summary)
            }

            // 5. Erweitert: Einstellungen
            ExpandRow(title: "Erweitert",
                      summary: "Priorität \(draft.priority ?? p.priority) · \(draft.minAmps)–\(draft.maxAmps) A",
                      expanded: $settingsOpen)
            if settingsOpen { settings }
        }
    }

    private var detailTopics: String {
        [
            ChargeView.identity(p).map { $0.kind != .noVehicle } == true ? "Fahrzeug" : nil,
            plan != nil ? "Ladefenster" : nil,
            p.status.planPriority != nil && online ? "Vorrang" : nil,
            p.status.pv != nil && online ? "PV-Rechnung" : nil,
            p.status.departure != nil && online ? "Abfahrt" : nil,
            online ? "Regelung" : nil,
        ].compactMap { $0 }.joined(separator: " · ")
    }

    @ViewBuilder
    private var actions: some View {
        let v = p.vehicle
        let vehicleItems: [(String, () -> Void)] = {
            var items: [(String, () -> Void)] = []
            if let v, v.sessionId != nil {
                if admin {
                    for c in cars where c.id != v.vehicleId { items.append(("Ändern auf \(c.name)", { correct(c.id) })) }
                }
            } else if v?.supported == true {
                for c in cars { items.append(("Freigeben für \(c.name)", { onRelease(c.id) })) }
            }
            if v?.pending != nil {
                items.append((cancelling ? "Wird zurückgenommen …" : "Freigabe zurücknehmen", onCancelRelease))
            }
            return items
        }()
        FlowLayout {
            MenuButton(label: modeLabel(draft.mode), enabled: editable,
                       items: ChargeModes.selectable(modes, draft.mode, p.config.mode).map { m -> (String, () -> Void) in
                           (ChargeModes.optionLabel(m), {
                               var d = draft
                               d.mode = m.id
                               onDraft(d)
                           })
                       })
            // Pausieren/Fortsetzen: darf jeder angemeldete Nutzer, nicht nur Admins
            if let pause = p.status.paused {
                Button("▶ Fortsetzen") { pauseAction("resume", pause.until) }
                    .buttonStyle(.borderedProminent)
                    .disabled(busy)
            } else if online {
                MenuButton(label: "⏸ Pausieren", enabled: !busy, items: [
                    ("Bis zum Abstecken", { pauseAction("pause", "unplug") }),
                    ("Bis ich fortsetze", { pauseAction("pause", "manual") }),
                ])
            }
            if !vehicleItems.isEmpty {
                MenuButton(label: "Fahrzeug", enabled: !busy && !cancelling, items: vehicleItems)
            }
        }
    }

    /// Ladestand von Hand und Grenzen für diesen Ladevorgang: darf jeder angemeldete Nutzer.
    @ViewBuilder
    private func sessionSection(_ s: ChargeSessionInfo) -> some View {
        let summary = ChargeSession.summary(s)
        if model.readOnly {
            if !summary.isEmpty { KeyValue("Ladegrenze", summary) }
        } else {
            ExpandRow(title: "Ladestand und Ladegrenze", summary: summary, expanded: $sessionOpen)
            if sessionOpen {
                ForEach(ChargeSession.hints(p, s), id: \.self) { Muted($0) }
                let percent = !busy && ChargeSession.vehicleKnown(p) && s.batteryKnown
                TileRow {
                    sessionField("Ladestand jetzt (%)", \.soc, invalid: sessionDraft.socInvalid, enabled: percent)
                    sessionField("Stopp bei (%)", \.limitSoc, invalid: sessionDraft.limitSocInvalid, enabled: percent)
                    sessionField("Höchstens laden (kWh)", \.limitKwh, invalid: sessionDraft.limitKwhInvalid, enabled: !busy)
                }
                Muted("Gilt nur für diesen Ladevorgang, bis zum Abstecken. Leeres Feld = keine Grenze.")
                Button("Übernehmen", action: saveSession)
                    .buttonStyle(.borderedProminent)
                    .disabled(busy || !sessionDraft.canSave)
            }
        }
    }

    private func sessionField(_ label: String, _ key: WritableKeyPath<ChargeSessionDraft, String>, invalid: Bool,
                              enabled: Bool) -> some View {
        LabeledField(label: label, text: Binding(get: { sessionDraft[keyPath: key] }, set: { text in
            guard text != sessionDraft[keyPath: key] else { return }
            var d = sessionDraft
            d[keyPath: key] = text
            onSessionDraft(d)
        }), keyboard: .decimalPad, invalid: invalid, enabled: enabled)
    }

    private var octopusPicker: some View {
        let current = vehicles.first { $0.id == draft.octopusDeviceId }
        let none = OctopusDevice(id: "", name: "– keins –")
        return PickerRow(label: "Gerät beim Stromanbieter",
                         current: current.map(ChargeView.deviceName) ?? draft.octopusDeviceId ?? "– wählen –",
                         options: [none] + vehicles, optionLabel: ChargeView.deviceName, enabled: editable) { d in
            var next = draft
            next.octopusDeviceId = d.id.isEmpty ? nil : d.id
            onDraft(next)
        }
    }

    /// Einstellungen (Admin): Gerät beim Stromanbieter, Priorität, Stromgrenzen, PV-Schwellen.
    @ViewBuilder
    private var settings: some View {
        if needsOctopus || draft.octopusDeviceId != nil { octopusPicker }
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Priorität")
                Muted("kleiner = wird zuerst versorgt, gilt auch für §14a")
            }
            Spacer()
            Stepper(value: Binding(get: { draft.priority ?? p.priority },
                                   set: { v in var d = draft; d.priority = min(max(v, 0), 1000); onDraft(d) }),
                    in: 0...1000) {
                Text("\(draft.priority ?? p.priority)").fontWeight(.semibold)
            }
            .fixedSize()
            .disabled(!editable)
        }
        if draft.mode != "manual" && draft.mode != "off" {
            ValueSlider(label: "Mindeststrom", valueText: "\(draft.minAmps) A", value: Double(draft.minAmps),
                        range: 6...32, step: 1, enabled: editable) { x in
                var d = draft
                d.minAmps = Fmt.roundInt(x)
                d.maxAmps = max(d.maxAmps, d.minAmps)
                onDraft(d)
            }
            ValueSlider(label: "Maximalstrom", valueText: "\(draft.maxAmps) A", value: Double(draft.maxAmps),
                        range: 6...32, step: 1, enabled: editable) { x in
                var d = draft
                d.maxAmps = Fmt.roundInt(x)
                d.minAmps = min(d.minAmps, d.maxAmps)
                onDraft(d)
            }
        } else {
            Muted("Stromgrenzen gelten nur, wenn das EMS regelt (nicht bei Manuell/Aus).")
        }
        if draft.mode == "auto" {
            ValueSlider(label: "Mindest-Überschuss", valueText: Fmt.kwh(draft.minSurplusKwh), value: draft.minSurplusKwh,
                        range: 0...40, step: 0.5, enabled: editable) { x in
                var d = draft
                d.minSurplusKwh = (x * 2).rounded() / 2
                onDraft(d)
            }
        }
        // Nur PV: Mindest-PV-Anteil und Verzögerungen (nur wenn das EMS die Felder kennt)
        if let share = draft.pvMinSharePct, PvExplain.showsShare(draft.mode) {
            let minW = Double(draft.minAmps * 230 * (p.status.phases ?? 1))
            ValueSlider(label: "Mindest-PV-Anteil", valueText: "\(share) %", value: Double(share), range: 0...100, step: 5,
                        enabled: editable) { x in
                var d = draft
                d.pvMinSharePct = Fmt.roundInt(x / 5) * 5
                onDraft(d)
            }
            Muted("Start ab \(share == 0 ? "messbarem Überschuss" : Fmt.power(minW * Double(share) / 100)). "
                + "Das Netz ergänzt höchstens bis zum Mindeststrom, darüber nur mit Überschuss.")
        }
        if PvExplain.showsDelays(draft.mode) {
            if let s = draft.startDelayS {
                ValueSlider(label: "Startverzögerung", valueText: s == 0 ? "sofort" : "\(s) s", value: Double(s),
                            range: 0...600, step: 10, enabled: editable) { x in
                    var d = draft
                    d.startDelayS = Fmt.roundInt(x / 10) * 10
                    onDraft(d)
                }
            }
            if let s = draft.stopDelayS {
                ValueSlider(label: "Stoppverzögerung", valueText: s == 0 ? "sofort" : "\(s) s", value: Double(s),
                            range: 0...1800, step: 10, enabled: editable) { x in
                    var d = draft
                    d.stopDelayS = Fmt.roundInt(x / 10) * 10
                    onDraft(d)
                }
            }
            if draft.startDelayS != nil {
                Muted("Der Mindest-PV-Anteil ist die Start-/Stopp-Schwelle, keine Garantie für null Netzbezug. "
                    + "In der Stoppverzögerung ergänzt das Netz den Mindeststrom. §14a, Stromkreise und "
                    + "Hausanschluss greifen immer sofort.")
            }
        }
    }

    // MARK: Aktionen

    private func correct(_ vehicleId: String) {
        guard let sid = p.vehicle?.sessionId else { return }
        busy = true
        model.run("Fahrzeug geändert", after: { busy = false; onFailed() }) {
            try await api.setSessionVehicle(sessionId: sid, vehicleId: vehicleId)
        }
    }

    private func pauseAction(_ action: String, _ until: String) {
        busy = true
        let msg = action == "pause" ? "\(p.name): Laden pausiert" : "\(p.name): Laden fortgesetzt"
        let id = p.wallboxId
        model.run(msg, after: { busy = false }) {
            do {
                onOverview(try await api.pauseCharging(id, action: action, until: until))
            } catch {
                onFailed()
                throw error
            }
        }
    }

    private func saveSession() {
        busy = true
        let body = sessionDraft.body
        let id = p.wallboxId
        model.run("\(p.name): übernommen", after: { busy = false }) {
            do {
                onSessionSaved(try await api.saveChargeSession(id, body))
            } catch {
                onFailed()
                throw error
            }
        }
    }

    private func save() {
        busy = true
        let body = draft
        let id = p.wallboxId
        model.run("\(p.name): gespeichert", after: { busy = false }) {
            do {
                onSaved(try await api.saveChargePoint(id, body))
            } catch {
                onFailed()
                throw error
            }
        }
    }
}

/// Aufgeklappte Fakten eines Ladepunkts: Fahrzeug, Ladefenster, Vorrang, PV-Rechnung, Abfahrt, Regelung.
private struct ChargePointDetails: View {
    let p: ChargePoint
    let modes: [ChargeModeOption]
    let live: ChargeState
    let plan: ChargeView.Plan?
    let summary: ChargeSummary.Summary

    var body: some View {
        let online = p.status.online != false
        let v = p.vehicle
        if let who = ChargeView.identity(p), who.kind != .noVehicle {
            KeyValue("Fahrzeug", who.label)
            let sub = [who.detail, v?.driverName.map { "Fahrer \($0)" }].compactMap { $0 }
            if !sub.isEmpty { Muted(sub.joined(separator: " · ")) }
            if let check = v?.check, let text = check.text, check.state != "doubt", v?.vehicleId != nil {
                let ok = check.state == "confirmed"
                KeyValue("Zuordnung", ok ? "bestätigt" : "noch offen", color: ok ? EmsColor.green : nil)
                Muted(text)
            }
        }
        if let plan {
            let value = plan.next.map { "\(plan.label) · \(Fmt.window($0.start, $0.end))" } ?? plan.label
            KeyValue("Ladefenster", value,
                     color: plan.kind == .active ? EmsColor.green : (plan.kind == .unknown ? EmsColor.amber : nil))
            if let device = plan.device {
                let source = p.status.octopusSource.flatMap { ChargeView.octopusSourceLabels[$0] }.map { " (\($0))" } ?? ""
                Muted(ChargeView.deviceName(device) + source)
            }
            if plan.stale && plan.next != nil { Muted("Stand veraltet, Abruf beim Stromanbieter gestört") }
            if let e = plan.error { Muted(e) }
        }
        if online {
            if let pp = p.status.planPriority {
                let line = PlanPriorityExplain.line(pp, fmtTarget: { Fmt.dateTime($0) })
                KeyValue("Vorrang", line.headline, color: line.kind.color)
                ForEach(line.details, id: \.self) { Muted($0) }
            }
            if let pv = p.status.pv {
                let line = PvExplain.line(pv) { Fmt.power($0) }
                KeyValue("PV-Überschuss", line.headline, color: line.kind.color)
                ForEach(line.details, id: \.self) { Muted($0) }
            }
            // Bilanzbereich: woher der Überschuss gerechnet wird (auch ohne Nur PV)
            if let supply = SupplyExplain.line(p.status.supply) { Muted(supply) }
            if let d = p.status.departure { DepartureFact(plan: d) }
            if let eff = ChargeView.effective(p, modes: modes) { KeyValue("Regelung", eff) }
            if let reason = p.status.decision?.reason, reason != summary.why { Muted(reason) }
            if let note = p.status.note, note != live.detail, note != summary.warning { Muted(note) }
            if p.status.octopusSynced == false { Muted("Stromanbieter wird angeglichen …") }
        }
    }
}
