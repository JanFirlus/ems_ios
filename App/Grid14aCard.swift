import EMSCore
import SwiftUI

extension EmsApi {
    /// GET /api/v1/grid14a; nil = älteres EMS ohne Quellenwahl.
    func loadGrid14a() async throws -> Grid14aStatus? {
        do {
            return try await get("/api/v1/grid14a", as: Grid14aStatus.self)
        } catch let e as ApiException where e.code == 404 {
            return nil
        }
    }

    /// Schreibender Aufruf, Antwort ist der neue §14a-Zustand.
    func grid14a(_ method: String, _ path: String, body: JSONObject? = nil) async throws -> Grid14aStatus {
        try EmsApi.decoder.decode(Grid14aStatus.self, from: try await sendRaw(method, path, body: body))
    }
}

/// §14a / Steuerbox (wie Grid14aCard.kt): Zustand und Quelle für alle, Quelle einstellen und
/// Test-Begrenzung für Admin/Installateur (gleiche API wie die Weboberfläche).
struct Grid14aCard: View {
    @Environment(AppModel.self) private var model
    @State private var loader: Loader<Grid14aStatus?>
    @State private var editing = false
    private let api: EmsApi

    init(api: EmsApi) {
        self.api = api
        _loader = State(initialValue: Loader { try await api.loadGrid14a() })
    }

    var body: some View {
        Group {
            if let data = loader.data ?? nil {
                card(data)
            } else if let e = loader.error {
                SectionCard("§14a / Steuerbox") { ErrorNote(e) }
            }
        }
        .polling(loader, every: 10)
    }

    private func card(_ data: Grid14aStatus) -> some View {
        SectionCard("§14a / Steuerbox", trailing: {
            if data.canEdit && !model.readOnly && !editing {
                Button("Quelle ändern") { editing = true }.font(.subheadline)
            }
        }) {
            if let head = Grid14a.headline(data.active, data.signalState, data.limitW, data.testActive, data.source.label) {
                ErrorNote(head)
            } else {
                Text("Keine Begrenzung")
            }
            KeyValue("Quelle", data.source.type == "legacy" ? "noch nicht gewählt (alle Quellen)" : data.source.label)
            if let line = Grid14a.signalLine(data.sourceSignal) { Muted(line) }
            if data.source.type == "ha" {
                Muted("§14a hängt an Home Assistant. Fällt HA aus, gilt nach der Wartezeit der Failsafe-Wert.")
            }
            let ignored = (data.sources ?? []).filter(\.ignored).compactMap(\.source)
            if !ignored.isEmpty { Muted("Nicht ausgewertet: \(ignored.joined(separator: ", "))") }
            if editing {
                Divider()
                Grid14aSourceEditor(api: api, data: data) { saved in
                    editing = false
                    if let saved { loader.set(saved) }
                }
            }
            if data.canEdit && !model.readOnly {
                Divider()
                Grid14aTestSection(api: api, data: data) { loader.set($0) }
            } else if let line = Grid14a.testLine(data.test) {
                Muted(line)
            }
            if let events = data.events, !events.isEmpty {
                Divider()
                Text("Ereignisse").font(.subheadline.weight(.semibold))
                ForEach(Array(events.prefix(8).enumerated()), id: \.offset) { _, e in
                    Muted("\(Fmt.dateTime(e.at))  \(e.text)" + (e.by.map { " (\($0))" } ?? ""))
                }
            }
        }
    }
}

private struct Grid14aSourceEditor: View {
    @Environment(AppModel.self) private var model
    let api: EmsApi
    let data: Grid14aStatus
    let onDone: (Grid14aStatus?) -> Void

    @State private var type: String
    @State private var values: [String: String]
    @State private var busy = false
    @State private var check: (ok: Bool, text: String)?
    @State private var confirmHa = false

    init(api: EmsApi, data: Grid14aStatus, onDone: @escaping (Grid14aStatus?) -> Void) {
        self.api = api
        self.data = data
        self.onDone = onDone
        let start = data.source.type == "legacy" ? "none" : data.source.type
        _type = State(initialValue: start)
        _values = State(initialValue: Grid14a.prefill(start, data.config, data.minimumW))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            PickerRow(label: "Quelle", current: data.types.first { $0.id == type }?.label ?? type,
                      options: data.types, optionLabel: { $0.label }) { t in
                type = t.id
                values = Grid14a.prefill(t.id, data.config, data.minimumW)
                check = nil
            }
            if let help = Grid14a.typeHelp[type] { Muted(help) }
            ForEach(Grid14a.fields(type, values["value_mode"], data.minimumW), id: \.key) { f in
                Grid14aSourceField(field: f, value: Binding(
                    get: { values[f.key] ?? "" },
                    set: { values[f.key] = $0 }
                ))
                .id("\(type)/\(f.key)")
            }
            if let check {
                if check.ok { Muted(check.text) } else { ErrorNote(check.text) }
            }
            HStack(spacing: 8) {
                Button("Abbrechen") { onDone(nil) }
                Spacer()
                if !["none", "eebus"].contains(type) {
                    Button("Prüfen", action: runCheck).buttonStyle(.bordered).disabled(busy)
                }
                Button("Speichern") { if type == "ha" { confirmHa = true } else { save() } }
                    .buttonStyle(.borderedProminent)
                    .disabled(busy)
            }
        }
        .alert("§14a über Home Assistant?", isPresented: $confirmHa) {
            Button("Trotzdem verwenden") { save() }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Dann hängt die Begrenzung an Home Assistant. Fällt HA aus, begrenzt das EMS nach der Wartezeit auf den Failsafe-Wert. Für Tests ist die Test-Begrenzung gedacht.")
        }
    }

    private func runCheck() {
        busy = true
        let body = Grid14a.body(type, values, data.minimumW)
        model.run(nil, after: { busy = false }) {
            let raw = try await api.sendRaw("POST", "/api/v1/grid14a/check", body: body)
            let result = try EmsApi.decoder.decode(JSONObject.self, from: raw)
            check = Grid14a.checkText(result)
        }
    }

    private func save() {
        busy = true
        var result: Grid14aStatus?
        let body = Grid14a.body(type, values, data.minimumW)
        model.run("§14a-Quelle gespeichert.", after: {
            busy = false
            if let result { onDone(result) }
        }) {
            result = try await api.grid14a("PUT", "/api/v1/grid14a/source", body: body)
        }
    }
}

private struct Grid14aSourceField: View {
    let field: Grid14aField
    @Binding var value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            switch field.kind {
            case "bool":
                SwitchRow(label: field.label, isOn: value == "true") { value = $0 ? "true" : "false" }
            case "select":
                PickerRow(label: field.label,
                          current: field.options.first { $0.0 == value }?.1 ?? (value.isEmpty ? "–" : value),
                          options: field.options.map(\.0),
                          optionLabel: { key in field.options.first { $0.0 == key }?.1 ?? key }) { value = $0 }
            default:
                Text(field.label).font(.caption).foregroundStyle(EmsColor.muted)
                Group {
                    if field.kind == "password" {
                        SecureField(field.placeholder ?? "", text: $value)
                    } else {
                        TextField(field.placeholder ?? "", text: $value)
                            .keyboardType(field.kind == "number" ? .decimalPad : .default)
                    }
                }
                .textFieldStyle(.roundedBorder)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            }
            if let help = field.help { Muted(help) }
        }
    }
}

private struct Grid14aTestSection: View {
    @Environment(AppModel.self) private var model
    let api: EmsApi
    let data: Grid14aStatus
    let onChanged: (Grid14aStatus) -> Void

    @State private var mode: String
    @State private var limit = ""
    @State private var minutes = "30"
    @State private var entity: String
    @State private var busy = false

    init(api: EmsApi, data: Grid14aStatus, onChanged: @escaping (Grid14aStatus) -> Void) {
        self.api = api
        self.data = data
        self.onChanged = onChanged
        _mode = State(initialValue: data.test?.mode ?? "manual")
        _entity = State(initialValue: data.test?.entityId ?? "")
    }

    private static let modes = [("manual", "fester Wert"), ("ha", "folgt HA-Entity")]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Test-Begrenzung").font(.subheadline.weight(.semibold))
            Muted("Simuliert §14a, ohne die Quelle zu ändern. Kann eine echte Begrenzung nur verschärfen, endet automatisch und steht überall als TEST.")
            if let line = Grid14a.testLine(data.test) { ErrorNote(line) }
            PickerRow(label: "Art", current: mode == "ha" ? "folgt HA-Entity" : "fester Wert",
                      options: Self.modes.map(\.0),
                      optionLabel: { m in Self.modes.first { $0.0 == m }?.1 ?? m }) { mode = $0 }
            LabeledField(label: "Leistung (W), z. B. \(Fmt.roundInt(data.minimumW))", text: $limit, keyboard: .decimalPad)
            LabeledField(label: "Dauer (min, max. \(data.maxTestMinutes))", text: $minutes, keyboard: .numberPad)
            if mode == "ha" {
                LabeledField(label: "Entity, z. B. input_boolean.test_14a", text: $entity)
            }
            HStack(spacing: 8) {
                Button(data.test != nil ? "Neu starten" : "Test starten", action: start)
                    .buttonStyle(.borderedProminent)
                    .disabled(busy)
                if data.test != nil {
                    Button("Test beenden", action: stop).buttonStyle(.bordered).disabled(busy)
                }
            }
        }
    }

    private func start() {
        busy = true
        let body = Grid14a.testBody(mode, limit, minutes, entity)
        model.run("Test-Begrenzung gestartet.", after: { busy = false }) {
            onChanged(try await api.grid14a("POST", "/api/v1/grid14a/test", body: body))
        }
    }

    private func stop() {
        busy = true
        model.run("Test-Begrenzung beendet.", after: { busy = false }) {
            onChanged(try await api.grid14a("DELETE", "/api/v1/grid14a/test"))
        }
    }
}
