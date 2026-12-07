import EMSCore
import SwiftUI

// Weitere Karten des Laden-Tabs (wie GridLimitCard, PlanPriorityCard, BatterySupportCard,
// OctopusDeviceCard in ChargingScreen.kt).

/// Lastmanagement am Hausanschluss: Zustand, Messwerte und Limit (Admin).
struct GridLimitCard: View {
    @Environment(AppModel.self) private var model
    let api: EmsApi
    let grid: GridLimit
    let admin: Bool
    let draft: GridDraft
    @Binding var expanded: Bool
    let onDraft: (GridDraft) -> Void
    let onSaved: (ChargingOverview) -> Void
    let onFailed: () -> Void

    @State private var busy = false

    var body: some View {
        let st = grid.status
        let editable = admin && !busy
        SectionCard("Lastmanagement · Hausanschluss", trailing: {
            if grid.config.enabled {
                Text(st.limiting ? "begrenzt" : "im Rahmen")
                    .font(.subheadline)
                    .foregroundStyle(st.limiting ? EmsColor.amber : EmsColor.green)
            }
        }) {
            // Älteres EMS ohne free_w: aus Budget minus laufender Ladung herleiten
            let free = st.freeW ?? st.headroomW.flatMap { h in st.chargingW.map { h - $0 } }
            if grid.config.enabled {
                Text(free.map { "\(Fmt.power(max(0, $0))) frei von \(Fmt.power(grid.limitW))" }
                    ?? "Limit \(Fmt.power(grid.limitW)), frei unbekannt (kein Netzzähler)")
            } else {
                Muted("Kein Hausanschluss-Limit gesetzt.")
            }
            if let note = st.note { Muted(note) }
            ExpandRow(title: admin ? "Messwerte und Einstellungen" : "Messwerte", expanded: $expanded)
            if expanded {
                if grid.config.enabled {
                    Muted("Limit: \(grid.config.mainFuseAmps) A × \(grid.config.phases) × 230 V − \(Fmt.power(grid.config.marginW)) Abstand")
                }
                if let v = st.gridImportW { KeyValue("Netzbezug", Fmt.power(v)) }
                if let v = st.gridExportW, v > 0 { KeyValue("Einspeisung", Fmt.power(v)) }
                if let v = st.chargingW { KeyValue("davon geregelte Ladepunkte", Fmt.power(v)) }
                if let v = st.baselineW {
                    KeyValue(st.basis == "static_reserve" ? "Haus ohne Laden (pauschal)" : "Haus ohne Laden", Fmt.power(v))
                }
                if let v = st.surplusW { KeyValue("PV-Überschuss", Fmt.power(v)) }
                if grid.config.enabled, let v = st.headroomW { KeyValue("Ladebudget gesamt", Fmt.power(max(0, v))) }
                if let a = grid.config.maxUnbalanceA { KeyValue("Schieflast-Grenze", "\(Fmt.roundInt(a)) A") }
                Muted("Stromkreise unterhalb des Hausanschlusses richtest du im Web-Dashboard unter Einstellungen → Lastmanagement ein.")
                if admin { editor(editable: editable) }
            }
        }
    }

    @ViewBuilder
    private func editor(editable: Bool) -> some View {
        Divider()
        SwitchRow(label: "Limit aktiv", isOn: draft.enabled, enabled: editable) { on in
            var d = draft
            d.enabled = on
            onDraft(d)
        }
        HStack(spacing: 12) {
            LabeledField(label: "Sicherung (A)",
                         text: Binding(get: { draft.fuse }, set: { t in
                             var d = draft
                             d.fuse = String(t.filter(\.isNumber).prefix(3))
                             onDraft(d)
                         }),
                         keyboard: .numberPad, invalid: draft.fuseA == nil, enabled: editable)
            LabeledField(label: "Abstand (W)",
                         text: Binding(get: { draft.margin }, set: { t in
                             var d = draft
                             d.margin = String(t.filter(\.isNumber).prefix(5))
                             onDraft(d)
                         }),
                         keyboard: .numberPad, invalid: draft.marginW == nil, enabled: editable)
        }
        Picker("Phasen", selection: Binding(get: { draft.phases }, set: { v in
            var d = draft
            d.phases = v
            onDraft(d)
        })) {
            Text("1-phasig").tag(1)
            Text("3-phasig").tag(3)
        }
        .pickerStyle(.segmented)
        .disabled(!editable)
        if let w = draft.effectiveW { Muted("Wirksam: \(Fmt.power(w))") }
        Button {
            guard let body = draft.body else { return }
            busy = true
            model.run("Hausanschluss-Limit gespeichert", after: { busy = false }) {
                do {
                    onSaved(try await api.saveGridLimit(body))
                } catch {
                    onFailed()
                    throw error
                }
            }
        } label: {
            Text("Speichern").frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .disabled(!editable || !draft.valid || !draft.changed)
    }
}

/// Mehrere Fahrzeuge: Vorrang nach Ladeziel – Reihenfolge und Einstellung (Admin).
struct PlanPriorityCard: View {
    @Environment(AppModel.self) private var model
    let api: EmsApi
    let pp: PlanPriority
    let overview: ChargingOverview
    let admin: Bool
    @Binding var expanded: Bool
    let onSaved: (ChargingOverview) -> Void

    @State private var edited: PlanPriorityConfig?
    @State private var busy = false

    var body: some View {
        let draft = edited ?? pp.config
        let editable = admin && !busy
        let lines = PlanPriorityExplain.summary(pp, name: { id in
            overview.points.first { $0.wallboxId == id }.map { $0.vehicle?.vehicleName ?? $0.name } ?? id
        })
        SectionCard("Mehrere Fahrzeuge · Vorrang nach Ladeziel") {
            ForEach(Array(lines.enumerated()), id: \.offset) { i, line in
                if i == 0 && pp.config.enabled && pp.status.order.count > 1 {
                    Text(line).fontWeight(.medium)
                } else if line.hasPrefix("Weicht aus") {
                    Text(line).foregroundStyle(EmsColor.amber)
                } else {
                    Muted(line)
                }
            }
            if admin {
                ExpandRow(title: "Einstellungen", expanded: $expanded)
                if expanded {
                    SwitchRow(label: "Fahrzeug mit dem frühesten Ladeziel hat Vorrang", isOn: draft.enabled, enabled: editable) {
                        var d = draft
                        d.enabled = $0
                        edited = d
                    }
                    if draft.enabled {
                        SwitchRow(label: "Immer (sonst nur, wenn das Lastmanagement nicht für alle reicht)",
                                  isOn: draft.scope == "always", enabled: editable) {
                            var d = draft
                            d.scope = $0 ? "always" : "limited"
                            edited = d
                        }
                        ValueSlider(label: "Rückkehr nach", valueText: "\(draft.releaseDelayS / 60) min",
                                    value: Double(draft.releaseDelayS / 60), range: 0...60, step: 1, enabled: editable) {
                            var d = draft
                            d.releaseDelayS = Fmt.roundInt($0) * 60
                            edited = d
                        }
                    }
                    Muted("Ziel: Abfahrtszeit, sonst Ladeziel beim Stromanbieter, sonst Günstig laden. Sofort zählt als jetzt. "
                        + "Wer ausweicht: der Stromanbieter plant nicht, lädt nur mit Mindeststrom, wenn der PV-Überschuss reicht.")
                    Button("Speichern") {
                        busy = true
                        model.run("Vorrang-Einstellung gespeichert", after: { busy = false }) {
                            onSaved(try await api.savePlanPriority(draft))
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!editable || draft == pp.config)
                }
            }
        }
        .onChange(of: pp.config) { _, _ in edited = nil }
    }
}

/// Hausakku und Autoladen: Zustand und Einstellung (Admin).
struct BatterySupportCard: View {
    @Environment(AppModel.self) private var model
    let api: EmsApi
    let b: BatterySupport
    let admin: Bool
    @Binding var expanded: Bool
    let onSaved: (ChargingOverview) -> Void

    @State private var edited: BatterySupportConfig?
    @State private var busy = false

    var body: some View {
        let st = b.status
        let draft = edited ?? b.config
        let editable = admin && !busy
        SectionCard("Hausakku und Autoladen") {
            if !b.config.enabled {
                Muted("Aus: bisheriges Verhalten (gemessener Netzsaldo, Akku nicht getrennt).")
            } else if let reason = st.reason {
                Text(reason).fontWeight(.medium).foregroundStyle(st.dataOk ? EmsColor.onBackground : EmsColor.amber)
            }
            if b.config.enabled && st.dataOk {
                let parts = [
                    st.soc.map { "Ladestand \(Fmt.roundInt($0)) %" },
                    st.powerW.map { $0 < 0 ? "entlädt \(Fmt.power(-$0))" : ($0 > 0 ? "lädt \(Fmt.power($0))" : "ruht") },
                    st.pvSurplusW.map { "PV-Überschuss \(Fmt.power($0))" },
                    st.batteryBudgetW.flatMap { $0 > 0 ? "Akku-Budget \(Fmt.power($0))" : nil },
                ].compactMap { $0 }
                if !parts.isEmpty { Muted(parts.joined(separator: " · ")) }
            }
            if let g = st.guardReason { Text(g).foregroundStyle(EmsColor.amber) }
            if st.lockActive { Text("Entladung gesperrt, solange das Auto lädt").foregroundStyle(EmsColor.amber) }
            if let e = st.lockError { ErrorNote(e) }
            if st.devices.isEmpty { Muted("Kein Hausakku eingerichtet.") }
            if admin || !st.devices.isEmpty {
                ExpandRow(title: admin ? "Speicher und Einstellungen" : "Speicher", expanded: $expanded)
            }
            if expanded {
                ForEach(st.devices, id: \.deviceId) { d in
                    Muted("\(d.name): \(d.problem ?? (d.canLock ? "Entladesperre möglich" : "keine Entladesperre"))"
                        + (d.priceControlled ? " · gesteuert von Günstige Zeiten" : ""))
                }
                if admin { editor(draft, editable: editable) }
            }
        }
        .onChange(of: b.config) { _, _ in edited = nil }
    }

    @ViewBuilder
    private func editor(_ draft: BatterySupportConfig, editable: Bool) -> some View {
        SwitchRow(label: "Hausakku beim PV-Laden berücksichtigen", isOn: draft.enabled, enabled: editable) {
            var d = draft
            d.enabled = $0
            edited = d
        }
        if draft.enabled {
            ValueSlider(label: "Mindest-SoC für Unterstützung", valueText: "\(Fmt.roundInt(draft.minSoc)) %",
                        value: draft.minSoc, range: 0...100, step: 5, enabled: editable) {
                var d = draft
                d.minSoc = Double(Fmt.roundInt($0 / 5) * 5)
                edited = d
            }
            SwitchRow(label: "Über dem Mindest-SoC darf der Akku das Auto stützen", isOn: draft.support, enabled: editable) {
                var d = draft
                d.support = $0
                edited = d
            }
            if draft.support {
                ValueSlider(label: "Höchstens", valueText: Fmt.power(draft.supportMaxW), value: draft.supportMaxW,
                            range: 0...11_000, step: 100, enabled: editable) {
                    var d = draft
                    d.supportMaxW = Double(Fmt.roundInt($0 / 100) * 100)
                    edited = d
                }
            }
            // Entladesperre nur anbieten, wenn ein Speicher sie kann (oder sie schon an ist)
            if b.status.lockAvailable || b.config.dischargeLock {
                SwitchRow(label: "Unter dem Mindest-SoC Entladung sperren, solange das Auto lädt", isOn: draft.dischargeLock,
                          enabled: editable) {
                    var d = draft
                    d.dischargeLock = $0
                    edited = d
                }
            }
        }
        Button("Speichern") {
            busy = true
            model.run("Hausakku-Einstellung gespeichert", after: { busy = false }) {
                onSaved(try await api.saveBatterySupport(draft))
            }
        }
        .buttonStyle(.borderedProminent)
        .disabled(!editable || draft == b.config)
    }
}

/// Fahrzeug beim Stromanbieter (Octopus): Ladestand, Planung, Smart Charging, Boost, Ladeziel.
struct OctopusDeviceCard: View {
    @Environment(AppModel.self) private var model
    let api: EmsApi
    let dev: OctopusDevice
    let admin: Bool
    let plan: ChargeView.Plan
    let chargingW: Double?
    @Binding var expanded: Bool
    let onChanged: () -> Void

    @State private var busy = false

    private func post(_ path: String, _ body: JSONObject, _ success: String) {
        busy = true
        let id = dev.id
        model.run(success, after: { busy = false; onChanged() }) {
            try await api.octopusDevice(id, path, body)
        }
    }

    var body: some View {
        let unknownColor = plan.kind == .unknown ? EmsColor.amber : EmsColor.onBackground
        // Planung ist keine Ladung: "Lädt mit …" nur bei frischer Telemetrie einer passenden Wallbox
        SectionCard(dev.name ?? dev.model ?? "Fahrzeug", trailing: {
            if let w = chargingW {
                Text("Lädt mit \(Fmt.power(w))").font(.subheadline).foregroundStyle(EmsColor.green)
            } else if dev.dispatchActive {
                Text("Ladefenster aktiv").font(.subheadline).foregroundStyle(EmsColor.green)
            }
        }) {
            let next = plan.next.map { "\(plan.label): \(Fmt.window($0.start, $0.end))" } ?? plan.label
            Text([dev.socPercent.map { "Ladestand \(Fmt.percent($0))" }, next].compactMap { $0 }.joined(separator: " · "))
                .foregroundStyle(unknownColor)
            if let o = Departures.overrideText(dev.targetOverride) { Text(o).foregroundStyle(EmsColor.green) }
            if dev.boostActive { Text("Boost aktiv: lädt sofort").foregroundStyle(EmsColor.amber) }
            ExpandRow(title: "Ladefenster, Ladeziel, Boost", summary: ChargeView.octopusStateLabel(dev.state),
                      expanded: $expanded)
            if expanded { details(unknownColor: unknownColor) }
        }
    }

    @ViewBuilder
    private func details(unknownColor: Color) -> some View {
        HStack(spacing: 10) {
            StatTile(label: "Ladestand", value: Fmt.percent(dev.socPercent),
                     sub: dev.batteryKwh.map { "Akku \(Fmt.kwh($0))" }, accent: EmsColor.green)
            // chargePointPowerOutput = bei Octopus hinterlegte Wallbox-Leistung, kein Messwert
            StatTile(label: "Octopus plant mit", value: dev.chargePowerKw.map { Fmt.power($0 * 1000) } ?? "–",
                     sub: ChargeView.octopusStateLabel(dev.state), accent: EmsColor.blue)
        }
        if let on = dev.smartCharging {
            SwitchRow(label: "Smart Charging", isOn: on, enabled: admin && !busy) {
                post("smart-charging", ["enabled": .bool($0)], $0 ? "Smart Charging an" : "Smart Charging pausiert")
            }
        }
        Toggle(isOn: Binding(get: { dev.boostActive }, set: {
            post("boost", ["active": .bool($0)], $0 ? "Boost gestartet" : "Boost beendet")
        })) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Boost (sofort laden)")
                Muted("Lädt jetzt zum aktuellen Preis")
            }
        }
        .tint(EmsColor.green)
        .disabled(!(admin && !busy))

        Divider()
        Text("Geplante Ladefenster").font(.subheadline.weight(.semibold))
        if !dev.planned.isEmpty {
            if plan.stale { Muted("Stand veraltet, Octopus-Abruf gestört") }
            ForEach(Array(dev.planned.prefix(6).enumerated()), id: \.offset) { _, d in
                KeyValue(Fmt.window(d.start, d.end), d.energyKwh.map { Fmt.kwh($0) } ?? "")
            }
        } else {
            Text(plan.label).foregroundStyle(unknownColor)
            if let e = plan.error { Muted(e) }
        }

        Divider()
        ChargeTargetEditor(dev: dev, enabled: admin && !busy) { soc, time in
            post("charge-target", ["target_soc": .number(soc), "target_time": .string(time)],
                 "Ladeziel gespeichert: \(Fmt.roundInt(soc)) % bis \(time)")
        }
    }
}

/// Ladeziel beim Stromanbieter: Ziel-Ladestand und Fertig-Uhrzeit (nur erlaubte Zeiten, kein Freitext).
private struct ChargeTargetEditor: View {
    let dev: OctopusDevice
    let enabled: Bool
    let onSave: (Double, String) -> Void

    @State private var soc: Double?
    @State private var time: String?

    var body: some View {
        let weekday = dev.schedules.first { $0.day == "MONDAY" } ?? dev.schedules.first
        let limits = dev.targetLimits
        let lo = limits?.min ?? 20
        let hi = max(limits?.max ?? 100, lo + 1)
        let step = max(limits?.step ?? 5, 1)
        let currentSoc = min(max(weekday?.max ?? 80, lo), hi)
        let currentTime = weekday?.time.map { String($0.prefix(5)) } ?? "07:00"
        // Nur Uhrzeiten, die Octopus annimmt (Std. 04:00–17:00 im 30-min-Raster)
        let options = Departures.timeSlots(limits?.timeFrom ?? "04:00", limits?.timeTo ?? "17:00",
                                           stepMin: Fmt.roundInt(limits?.timeStep ?? 30))
        let s = soc ?? currentSoc
        let t = time ?? currentTime

        VStack(alignment: .leading, spacing: 8) {
        Text("Ladeziel (Mo–Fr und Sa–So)").font(.subheadline.weight(.semibold))
        ValueSlider(label: "Ziel-Ladestand", valueText: "\(Fmt.roundInt(s)) %", value: s, range: lo...hi, step: step,
                    enabled: enabled) { soc = $0 }
        PickerRow(label: "Fertig um", current: "\(t) Uhr", options: options, optionLabel: { "\($0) Uhr" },
                  enabled: enabled) { time = $0 }
        Button {
            onSave(Double(Fmt.roundInt(s)), t)
        } label: {
            Text("Speichern").frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .disabled(!enabled || !options.contains(t)
                  || (Fmt.roundInt(s) == Fmt.roundInt(currentSoc) && t == currentTime))
        if let from = limits?.timeFrom, let to = limits?.timeTo { Muted("Erlaubt: \(from)–\(to) Uhr") }
        }
        // Neuer Stand vom Stromanbieter: Eingaben zurücksetzen
        .onChange(of: "\(dev.id)|\(currentSoc)|\(currentTime)") { _, _ in
            soc = nil
            time = nil
        }
    }
}
