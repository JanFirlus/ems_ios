import EMSCore
import SwiftUI

extension Departures.Kind {
    var color: Color { self == .hold ? EmsColor.onBackground : EmsColor.green }
}

/// Zeile "Abfahrt" in der Ladepunkt-Karte.
struct DepartureFact: View {
    let plan: DeparturePlan

    var body: some View {
        let s = Departures.state(plan)
        KeyValue("Abfahrt", (plan.vehicleName.map { "\($0): " } ?? "") + s.label, color: s.kind.color)
        ForEach(s.details, id: \.self) { Muted($0) }
    }
}

/// Einstieg im Laden-Tab.
struct DeparturesEntryCard: View {
    let data: DeparturesOverview
    let onOpen: () -> Void

    var body: some View {
        SectionCard("Abfahrtszeiten", trailing: { Image(systemName: "clock").foregroundStyle(EmsColor.muted) }) {
            let next = data.vehicles.filter { $0.nextAt != nil }.min { ($0.nextAt ?? "") < ($1.nextAt ?? "") }
            Muted(next.map { "Nächste: \($0.vehicleName) \(Departures.fmt($0.nextAt)) mit \($0.nextTargetSoc.map { String(Fmt.roundInt($0)) } ?? "?") %" }
                ?? "Wann muss welches Auto wie voll sein? Das EMS lädt so spät wie möglich, mit PV, günstigen Zeiten oder Octopus.")
            Button(action: onOpen) {
                Text("Abfahrtszeiten öffnen").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
    }
}

/// Abfahrtszeiten je Fahrzeug anlegen, bearbeiten, löschen (wie DeparturesScreen.kt).
struct DeparturesView: View {
    @Environment(AppModel.self) private var model
    private let api: EmsApi
    @State private var loader: Loader<DeparturesOverview?>
    @State private var draft: DepartureDraft?
    @State private var busy = false

    init(api: EmsApi) {
        self.api = api
        _loader = State(initialValue: Loader { try await api.loadDepartures() })
    }

    var body: some View {
        let data = loader.data ?? nil
        ScreenList(onRefresh: { await loader.reload() }) {
            FreshnessNote(freshness: loader.freshness(), error: loader.error).fullRow(maxWidth: nil)
            if let data {
                if data.vehicles.isEmpty { Muted("Erst ein Fahrzeug anlegen, dann Abfahrtszeiten dafür.").fullRow() }
                if let d = draft {
                    DepartureForm(draft: d, data: data, busy: busy,
                                  onChange: { draft = $0 }, onSave: save, onCancel: { draft = nil },
                                  onDelete: d.id.map { id in { delete(id) } })
                        .card(weight: 3)
                } else if !model.readOnly, let first = data.vehicles.first {
                    Button {
                        draft = DepartureDraft(vehicleId: first.vehicleId)
                    } label: {
                        Text("Abfahrt anlegen").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .frame(maxWidth: 420)
                    .fullRow(maxWidth: nil)
                }
                ForEach(data.vehicles, id: \.vehicleId) { v in vehicleCard(v, data: data) }
                DepartureConfigCard(api: api, config: data.config, admin: api.isAdmin) { loader.set($0) }
                    .card(weight: 2.5)
                Muted("Bis zum Spätstart lädt das Auto nur mit PV-Überschuss (über der Akkuschonungs-Grenze nicht weiter). "
                    + "Mit Octopus bleibt Smart Charging bis dahin pausiert und wird dann mit Ziel und Abfahrts-Uhrzeit aktiviert. "
                    + "Mit dynamischem Tarif oder Zeitfenstern lädt das EMS in den günstigsten Zeiten vor der Abfahrt.")
                    .fullRow()
            } else if !loader.loading && loader.error == nil && loader.receivedAt != nil {
                Muted("Abfahrtszeiten sind in diesem EMS nicht aktiviert (Einstellungen → Funktionen).").fullRow()
            }
        }
        .navigationTitle("Abfahrtszeiten")
        .polling(loader, every: 30)
    }

    private func vehicleCard(_ v: DepartureVehicle, data: DeparturesOverview) -> some View {
        SectionCard(v.vehicleName) {
            Muted(v.nextAt.map { "Nächste Abfahrt \(Departures.fmt($0)) mit \(v.nextTargetSoc.map { String(Fmt.roundInt($0)) } ?? "?") %" }
                ?? "Keine Abfahrt geplant")
            if let plan = v.plan {
                let s = Departures.state(plan)
                Text((v.wallboxName.map { "\($0): " } ?? "") + s.label).fontWeight(.medium).foregroundStyle(s.kind.color)
                ForEach(s.details, id: \.self) { Muted($0) }
            }
            let mine = data.items.filter { $0.vehicleId == v.vehicleId }
            if !mine.isEmpty { Divider() }
            ForEach(mine, id: \.id) { item in
                let active = item.enabled && item.nextAt != nil
                let suffix = !item.enabled ? " (aus)" : (item.nextAt == nil ? " (vorbei)" : "")
                HStack {
                    Text(Departures.itemText(item) + suffix)
                        .foregroundStyle(active ? EmsColor.onBackground : EmsColor.muted)
                    Spacer()
                    if !model.readOnly {
                        Button("Bearbeiten") { draft = DepartureDraft.of(item) }.disabled(busy)
                    }
                }
            }
        }
    }

    private func save(_ d: DepartureDraft) {
        busy = true
        model.run("Abfahrt gespeichert.", after: { busy = false }) {
            loader.set(try await api.saveDeparture(d))
            draft = nil
        }
    }

    private func delete(_ id: String) {
        busy = true
        model.run("Abfahrt gelöscht.", after: { busy = false }) {
            loader.set(try await api.deleteDeparture(id))
            draft = nil
        }
    }
}

private struct DepartureForm: View {
    let draft: DepartureDraft
    let data: DeparturesOverview
    let busy: Bool
    let onChange: (DepartureDraft) -> Void
    let onSave: (DepartureDraft) -> Void
    let onCancel: () -> Void
    let onDelete: (() -> Void)?

    private static let weekdayNames = ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"]
    private static let times = Departures.timeSlots("00:00", "23:45", stepMin: 15)

    private func change(_ f: (inout DepartureDraft) -> Void) {
        var d = draft
        f(&d)
        onChange(d)
    }

    var body: some View {
        SectionCard(draft.id == nil ? "Neue Abfahrt" : "Abfahrt bearbeiten") {
            let car = data.vehicles.first { $0.vehicleId == draft.vehicleId }
            PickerRow(label: "Fahrzeug", current: car?.vehicleName ?? "– wählen –", options: data.vehicles,
                      optionLabel: { $0.vehicleName }, enabled: !busy) { v in change { $0.vehicleId = v.vehicleId } }
            Picker("Art", selection: Binding(get: { draft.kind }, set: { k in change { $0.kind = k } })) {
                Text("wiederkehrend").tag("weekly")
                Text("einmalig").tag("once")
            }
            .pickerStyle(.segmented)
            if draft.kind == "weekly" {
                HStack(spacing: 6) {
                    ForEach(0..<7, id: \.self) { i in
                        let on = draft.weekdays.contains(i)
                        Button {
                            change { if on { $0.weekdays.remove(i) } else { $0.weekdays.insert(i) } }
                        } label: {
                            Text(Self.weekdayNames[i])
                                .font(.subheadline.weight(on ? .semibold : .regular))
                                .frame(maxWidth: .infinity, minHeight: 32)
                                .background(on ? EmsColor.primary.opacity(0.18) : EmsColor.surfaceHigh,
                                            in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                // Ohne das reagiert auf dem iPad die Mitte der Taste nicht
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                if draft.weekdays.isEmpty { Muted("Mindestens einen Wochentag wählen.") }
            } else {
                PickerRow(label: "Tag", current: Departures.dayLabel(draft.date),
                          options: Departures.nextDays(LocalDate.today(in: Departures.zone)),
                          optionLabel: { Departures.dayLabel($0) }, enabled: !busy) { day in change { $0.date = day } }
            }
            PickerRow(label: "Abfahrt um", current: "\(draft.time) Uhr", options: Self.times,
                      optionLabel: { "\($0) Uhr" }, enabled: !busy) { t in change { $0.time = t } }
            ValueSlider(label: "Ziel-Ladestand", valueText: "\(Fmt.roundInt(draft.targetSoc)) %", value: draft.targetSoc,
                        range: 10...100, step: 5, enabled: !busy) { v in change { $0.targetSoc = Double(Fmt.roundInt(v / 5) * 5) } }
            LabeledField(label: "Bezeichnung (optional)",
                         text: Binding(get: { draft.label }, set: { t in change { $0.label = String(t.prefix(60)) } }),
                         enabled: !busy)
            SwitchRow(label: "aktiv", isOn: draft.enabled, enabled: !busy) { on in change { $0.enabled = on } }
            HStack(spacing: 12) {
                if let onDelete {
                    Button("Löschen", role: .destructive, action: onDelete).disabled(busy)
                }
                Spacer()
                Button("Abbrechen", action: onCancel).disabled(busy)
                Button("Speichern") { onSave(draft) }
                    .buttonStyle(.borderedProminent)
                    .disabled(busy || !draft.valid)
            }
        }
    }
}

private struct DepartureConfigCard: View {
    @Environment(AppModel.self) private var model
    let api: EmsApi
    let config: DepartureConfig
    let admin: Bool
    let onSaved: (DeparturesOverview) -> Void

    @State private var edited: DepartureConfigDraft?
    @State private var busy = false

    var body: some View {
        let d = edited.flatMap { $0.base == config ? $0 : nil } ?? DepartureConfigDraft(config)
        let editable = admin && !busy
        func set(_ f: (inout DepartureConfigDraft) -> Void) {
            var x = d
            f(&x)
            edited = x
        }
        let holds = [("pv", "mit PV-Überschuss laden"), ("off", "nicht laden")]
        return SectionCard("Wie wird gerechnet?") {
            Muted("Spätstart = Abfahrt − Ladedauer × Sicherheitsfaktor − Puffer.")
            LabeledField(label: "Puffer (min)", text: Binding(get: { d.buffer }, set: { t in set { $0.buffer = t } }),
                         keyboard: .numberPad, invalid: d.bufferV == nil, enabled: editable)
            LabeledField(label: "Sicherheitsfaktor (1–3)", text: Binding(get: { d.factor }, set: { t in set { $0.factor = t } }),
                         keyboard: .decimalPad, invalid: d.factorV == nil, enabled: editable)
            PickerRow(label: "Vor dem Spätstart (Octopus)",
                      current: holds.first { $0.0 == d.hold }?.1 ?? d.hold, options: holds,
                      optionLabel: { $0.1 }, enabled: editable) { h in set { $0.hold = h.0 } }
            LabeledField(label: "Akkuschonung bis (%, leer = aus)",
                         text: Binding(get: { d.care }, set: { t in set { $0.care = t } }),
                         keyboard: .numberPad, invalid: !d.care.isEmpty && d.careV == nil, enabled: editable)
            ValueSlider(label: "Rest über der Grenze in den letzten", valueText: Fmt.fixed(d.window, 1) + " h",
                        value: d.window, range: 0.5...12, step: 0.5, enabled: editable) { v in set { $0.window = (v * 2).rounded() / 2 } }
            if admin {
                Button {
                    guard let body = d.body else { return }
                    busy = true
                    model.run("Einstellungen übernommen.", after: { busy = false }) {
                        onSaved(try await api.saveDepartureConfig(body))
                        edited = nil
                    }
                } label: {
                    Text("Übernehmen").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!d.valid || busy)
            } else {
                Muted("Ändern nur für Admins.")
            }
        }
    }
}
