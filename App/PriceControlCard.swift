import EMSCore
import SwiftUI

extension EmsApi {
    /// GET /api/v1/price-control; nil = älteres EMS ohne Endpunkt.
    func loadPriceControl() async throws -> PriceControl? {
        do {
            return try await get("/api/v1/price-control", as: PriceControl.self)
        } catch let e as ApiException where e.code == 404 {
            return nil
        }
    }
}

/// "Günstige Zeiten nutzen" (wie PriceControlCard.kt): Zustand je Regel für alle,
/// Bearbeiten für Admins. Formularfelder kommen aus der API.
struct PriceControlCard: View {
    let api: EmsApi
    let data: PriceControl
    let onSaved: (PriceControl) -> Void
    @State private var editing = false

    var body: some View {
        let names = Dictionary(data.devices.map { ($0.deviceId, $0.name) }, uniquingKeysWith: { a, _ in a })
        SectionCard("Günstige Zeiten", trailing: {
            if api.isAdmin && !data.devices.isEmpty && !editing {
                Button("Bearbeiten") { editing = true }
            }
        }) {
            Muted("Preisquelle: \(data.priceSourceLabel ?? "–"). "
                + (data.priceNote ?? (data.dynamic ? "" : "Fester Strompreis – die Geräte schalten nur über die Preisgrenze.")))
            if editing {
                PriceControlEditor(api: api, data: data) { saved in
                    editing = false
                    if let saved { onSaved(saved) }
                }
            } else {
                if data.rules.isEmpty { Muted("Keine Regel. Wärmepumpe oder Speicher hier in günstige Zeiten legen.") }
                ForEach(Array(data.rules.enumerated()), id: \.offset) { _, rule in
                    ruleView(rule, names: names)
                }
            }
        }
    }

    @ViewBuilder
    private func ruleView(_ rule: JSONObject, names: [String: String]) -> some View {
        let dev = PriceControls.str(rule, "device_id")
        let method = PriceControls.method(data, PriceControls.str(rule, "method"))
        Divider()
        Text(dev.flatMap { names[$0] } ?? dev ?? "–").font(.subheadline.weight(.semibold))
        Muted(method?.label ?? "")
        if PriceControls.bool(rule, "enabled") == false { Muted("ausgeschaltet") }
        if let d = PriceControls.decision(rule) {
            Text((d.active ? "● " : "○ ") + "Jetzt: " + (d.stateLabel ?? (d.active ? "aktiv" : "aus")))
                .foregroundStyle(d.active ? EmsColor.green : EmsColor.onBackground)
            if !d.reason.isEmpty { Muted(d.reason) }
            if let need = d.needKwh, need > 0 { Muted("Es fehlen noch \(Fmt.kwh(need))") }
            if !d.windows.isEmpty {
                Muted("Günstige Zeiten: " + d.windows.map { Fmt.window($0.0, $0.1) }.joined(separator: ", "))
            }
        }
        if let e = PriceControls.str(rule, "error") { ErrorNote(e) }
    }
}

private struct PriceControlEditor: View {
    @Environment(AppModel.self) private var model
    let api: EmsApi
    let data: PriceControl
    let onDone: (PriceControl?) -> Void

    @State private var rules: [JSONObject] = []
    @State private var loaded = false
    @State private var saving = false
    /// Neuer Schlüssel je Gerätewechsel, damit Textfelder neu gefüllt werden
    @State private var generation = 0

    private func update(_ i: Int, _ f: (JSONObject) -> JSONObject) {
        guard rules.indices.contains(i) else { return }
        rules[i] = f(rules[i])
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(rules.enumerated()), id: \.offset) { i, rule in
                ruleEditor(i, rule)
            }
            Button {
                if let r = PriceControls.newRule(data, rules) { rules.append(r) } else { model.notify("Alle Geräte haben schon eine Regel.") }
            } label: {
                Text("+ Regel").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            HStack {
                Spacer()
                Button("Abbrechen") { onDone(nil) }
                Button("Speichern", action: save)
                    .buttonStyle(.borderedProminent)
                    .disabled(saving)
            }
        }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            rules = data.rules.map { PriceControls.prefill(data, $0) }
        }
    }

    @ViewBuilder
    private func ruleEditor(_ i: Int, _ rule: JSONObject) -> some View {
        let dev = PriceControls.device(data, PriceControls.str(rule, "device_id"))
        let methods = data.methods.filter { m in dev.map { $0.methods.contains(m.id) } ?? true }
        let method = PriceControls.method(data, PriceControls.str(rule, "method"))
        Divider()
        PickerRow(label: "Gerät", current: dev?.name ?? "–", options: data.devices, optionLabel: { $0.name }) { picked in
            update(i) { PriceControls.forDevice(data, picked, $0) }
            generation += 1
        }
        PickerRow(label: "Steuerung", current: method?.label ?? "–", options: methods, optionLabel: { $0.label }) { m in
            update(i) { PriceControls.prefill(data, PriceControls.withValue($0, "method", .string(m.id))) }
            generation += 1
        }
        ForEach((method?.fields ?? []).filter { PriceControls.visible($0, dev) }, id: \.key) { f in
            FieldInput(field: f, options: PriceControls.options(f, data, rule), rule: rule) { value in
                update(i) { PriceControls.withValue($0, f.key, value) }
            }
            .id("\(generation)/\(i)/\(f.key)")
        }
        SwitchRow(label: "aktiv", isOn: PriceControls.bool(rule, "enabled") != false) { on in
            update(i) { PriceControls.withValue($0, "enabled", .bool(on)) }
        }
        Button("Regel entfernen", role: .destructive) {
            rules.remove(at: i)
            generation += 1
        }
    }

    private func save() {
        saving = true
        let body = PriceControls.putBody(data, rules)
        var result: PriceControl?
        model.run("Günstige Zeiten gespeichert.", after: {
            saving = false
            if let result { onDone(result) }
        }) {
            let raw = try await api.sendRaw("PUT", "/api/v1/price-control", body: body)
            result = try EmsApi.decoder.decode(PriceControl.self, from: raw)
        }
    }
}

/// Formularfeld aus einer API-Feldbeschreibung (bool, select/device/contact, Zahl, Text, Uhrzeit).
struct FieldInput: View {
    let field: PriceField
    let options: [PriceOption]
    let rule: JSONObject
    let onChange: (JSONValue) -> Void
    @State private var text: String?

    var body: some View {
        let label = field.label + (field.unit.map { " (\($0))" } ?? "")
        VStack(alignment: .leading, spacing: 4) {
            switch field.type {
            case "bool":
                SwitchRow(label: label, isOn: PriceControls.checked(rule, field)) { onChange(.bool($0)) }
            case "select", "device", "contact":
                let cur = PriceControls.str(rule, field.key)
                PickerRow(label: label, current: options.first { $0.value == cur }?.label ?? "–", options: options,
                          optionLabel: { $0.label }) { onChange(.string($0.value)) }
            default:
                Text(label).font(.caption.weight(.medium)).foregroundStyle(EmsColor.muted)
                TextField(field.placeholder ?? (field.type == "time" ? "HH:MM" : ""),
                          text: Binding(get: { text ?? PriceControls.text(rule, field) }, set: { t in
                              text = t
                              onChange(PriceControls.parse(field, t))
                          }))
                    .keyboardType(field.type == "number" ? .decimalPad : .default)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(EmsColor.surfaceHigh, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            if let help = field.help { Muted(help) }
        }
    }
}
