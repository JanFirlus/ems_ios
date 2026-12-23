import EMSCore
import SwiftUI

/// Bereich Heizung (wie HeatingScreen.kt): Wärmepumpen, Brauchwasser, Wetter und als Admin
/// die Leistungsquelle je Wärmepumpe.
struct HeatingView: View {
    private let api: EmsApi
    @State private var overview: Loader<HeatingOverview>
    @State private var editing: String?

    init(api: EmsApi) {
        self.api = api
        _overview = State(initialValue: Loader { try await api.get("/api/v1/heating/overview", as: HeatingOverview.self) })
    }

    static func num(_ v: Double?, _ digits: Int = 1) -> String { v.map { Fmt.fixed($0, digits) } ?? "–" }

    var body: some View {
        let data = overview.data
        ScreenList(onRefresh: { await overview.reload() }) {
            if let e = overview.error { ErrorNote(e).fullRow(maxWidth: nil) }
            if let data, !data.configured {
                Muted("Noch keine Wärmepumpe zugeordnet. Im Web unter Einstellungen → Heizung die Geräte zuordnen.").fullRow()
            }
            ForEach((data?.heatpumps ?? []) + (data?.waterHeaters ?? []), id: \.deviceId) { hp in
                // Editor bleibt direkt unter seiner Wärmepumpe, auch bei mehreren Spalten
                VStack(spacing: Adaptive.spacing) {
                    HeatPumpCard(hp: hp, admin: api.isAdmin) {
                        editing = editing == hp.deviceId ? nil : hp.deviceId
                    }
                    if editing == hp.deviceId {
                        PowerSourceEditor(api: api, hp: hp) {
                            editing = nil
                            Task { await overview.reload() }
                        }
                    }
                }
            }
            let weather = (data?.outdoor ?? []) + (data?.irradiance ?? [])
            if !weather.isEmpty {
                SectionCard("Wetter") {
                    ForEach(Array(weather.enumerated()), id: \.offset) { _, w in
                        let irradiance = w.role == "weather_irradiance"
                        KeyValue(w.name, w.value == nil ? "–" : Self.num(w.value, irradiance ? 0 : 1) + (irradiance ? " W/m²" : " °C"))
                        if w.min24h != nil { Muted("24 h: \(Self.num(w.min24h)) bis \(Self.num(w.max24h)) °C") }
                    }
                }
            }
        }
        .polling(overview, every: 30)
    }
}

private struct HeatPumpCard: View {
    let hp: HeatEntry
    let admin: Bool
    let onEdit: () -> Void

    private func num(_ v: Double?, _ d: Int = 1) -> String { HeatingView.num(v, d) }

    var body: some View {
        let ps = hp.powerSource
        SectionCard(hp.name + (hp.model.map { " · \($0)" } ?? ""), trailing: {
            if let label = hp.demand?.label {
                Text(label).font(.caption).lineLimit(2).foregroundStyle(EmsColor.muted)
            }
        }) {
            KeyValue(ps != nil ? "Leistung (gemessen)" : "Leistung", Fmt.power(hp.value))
            if let ps {
                Muted("Quelle: " + ps.parts.map { p in
                    (p.sign < 0 ? "− " : "") + p.name + (p.key.isEmpty ? "" : " · \(p.key)") + " " + Fmt.power(p.value)
                }.joined(separator: "  "))
                if let e = ps.error { ErrorNote(e) }
            }
            if hp.energyTodayKwh != nil {
                KeyValue("Strom heute / 7 Tage", "\(num(hp.energyTodayKwh)) / \(num(hp.energy7dKwh, 0)) kWh")
                if ps != nil, let d = hp.deviceEnergyTodayKwh { Muted("Anlage meldet heute \(num(d)) kWh") }
            }
            if hp.heatTodayKwh != nil {
                KeyValue("Wärme heute / 7 Tage", "\(num(hp.heatTodayKwh)) / \(num(hp.heat7dKwh, 0)) kWh")
            }
            if hp.workFactorToday != nil || hp.workFactor7d != nil {
                KeyValue(ps != nil ? "Arbeitszahl gemessen heute / 7 T." : "Arbeitszahl heute / 7 T.",
                         "\(num(hp.workFactorToday, 2)) / \(num(hp.workFactor7d, 2))")
            }
            if let t = hp.thermalW { KeyValue("thermisch", Fmt.power(t)) }
            if let c = hp.cop { KeyValue("COP", num(c, 2)) }
            if let room = hp.demand?.room, room.actual != nil || room.target != nil {
                KeyValue("Raum Ist / Soll", "\(num(room.actual)) / \(num(room.target)) °C")
            }
            if let dhw = hp.demand?.dhw, dhw.actual != nil || dhw.target != nil {
                KeyValue("Warmwasser Ist / Soll", "\(num(dhw.actual)) / \(num(dhw.target)) °C")
            }
            if let mode = hp.operatingMode {
                KeyValue("Betriebsart", mode + (hp.operatingProgram.map { " · \($0)" } ?? ""))
            }
            if let on = hp.compressorActive {
                KeyValue("Verdichter", on ? (hp.defrosting == true ? "läuft (Abtauen)" : "läuft") : "aus")
            }
            if let e = hp.error { Muted(e) }
            if admin {
                Button(action: onEdit) {
                    Text("Leistungsquelle einstellen").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
    }
}

private struct PowerSourceEditor: View {
    @Environment(AppModel.self) private var model
    let api: EmsApi
    let hp: HeatEntry
    let onDone: () -> Void

    @State private var config: HeatDeviceConfig?
    @State private var options: [PowerOption] = []
    @State private var main: PowerTerm?
    @State private var subtract: [PowerTerm] = []
    @State private var error: String?
    @State private var saving = false

    private func label(_ t: PowerTerm?) -> String? {
        t.map { term in options.first { $0.term == term }?.label ?? HeatPower.termLabel(term, [:]) }
    }

    var body: some View {
        SectionCard("Leistungsquelle · \(hp.name)") {
            Muted("Misst ein Zähler mehr als diese Wärmepumpe (z. B. Shelly 3EM für die ganze UV Heizung), die Unterzähler dahinter abziehen (z. B. 1PM der Brauchwasser-WP). Gesamtleistung passt für 230-V-Verdichter und 3-phasigen Heizstab. Der Zähler zählt dann nicht noch einmal als eigenes Gerät.")
            if let error { ErrorNote(error) }
            if config == nil && error == nil { Muted("Wird geladen …") }
            termPicker("Zähler", label(main) ?? "automatisch (Gerät selbst)", options, emptyLabel: "automatisch (Gerät selbst)") { picked in
                main = picked
                if picked == nil { subtract = [] }
            }
            if let main {
                ForEach(Array(subtract.enumerated()), id: \.offset) { i, t in
                    HStack {
                        termPicker(i == 0 ? "abzüglich" : "", label(t) ?? "–", options.filter { $0.term != main }) { picked in
                            if let picked { subtract[i] = picked } else { subtract.remove(at: i) }
                        }
                        Button {
                            subtract.remove(at: i)
                        } label: {
                            Image(systemName: "xmark.circle")
                        }
                        .accessibilityLabel("Unterzähler entfernen")
                    }
                }
                if subtract.count < HeatPower.maxSubtract {
                    termPicker(subtract.isEmpty ? "abzüglich" : "", "+ Unterzähler",
                               options.filter { $0.term != main && !subtract.contains($0.term) }, emptyLabel: nil) { picked in
                        if let picked { subtract.append(picked) }
                    }
                }
            }
            HStack {
                Spacer()
                Button("Abbrechen", action: onDone)
                Button("Speichern", action: save)
                    .buttonStyle(.borderedProminent)
                    .disabled(saving || config == nil)
            }
        }
        .task(id: hp.deviceId) { await load() }
    }

    private func termPicker(_ label: String, _ current: String, _ options: [PowerOption], emptyLabel: String? = "entfernen",
                            onPick: @escaping (PowerTerm?) -> Void) -> some View {
        HStack {
            if !label.isEmpty { Text(label).frame(minWidth: 90, alignment: .leading).fixedSize() }
            Menu {
                if let emptyLabel { Button(emptyLabel) { onPick(nil) } }
                ForEach(options, id: \.term) { o in Button(o.label) { onPick(o.term) } }
            } label: {
                Text(current).lineLimit(2).multilineTextAlignment(.leading)
            }
            Spacer(minLength: 0)
        }
    }

    private func load() async {
        do {
            let devices = try await api.get("/api/v1/devices", as: [HeatDeviceConfig].self)
            let sources = try await api.get("/api/v1/heating/temperature-sources", as: SourceDevices.self)
            let cfg = devices.first { $0.id == hp.deviceId }
            config = cfg
            options = HeatPower.options(sources.devices, ownId: hp.deviceId)
            if let parsed = HeatPower.parse(cfg?.heatSources) {
                main = parsed.main
                subtract = parsed.subtract
            }
        } catch is CancellationError {
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func save() {
        saving = true
        let source = main.map { PowerSource($0, subtract) }
        let body = HeatPower.patchBody(config?.heatSources, source)
        let id = hp.deviceId
        model.run("Leistungsquelle gespeichert.", after: { saving = false; onDone() }) {
            _ = try await api.sendRaw("PATCH", "/api/v1/devices/" + EmsApi.pathEnc(id), body: body)
        }
    }
}
