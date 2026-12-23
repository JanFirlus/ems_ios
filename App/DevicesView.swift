import EMSCore
import SwiftUI

/// Geräte (wie DevicesScreen.kt): nach Funktion gruppiert oder als Stromkreis-Baum,
/// Schalter, Wallbox- und Speicher-Bedienung, Steuerkontakte von Wärmepumpen.
struct DevicesView: View {
    private let api: EmsApi
    @State private var status: Loader<[DeviceStatus]>
    @State private var infos: Loader<[DeviceInfo]>
    @State private var circuits: Loader<CircuitTree>
    @State private var expanded: Set<String> = []
    @State private var view = "groups"

    init(api: EmsApi) {
        self.api = api
        _status = State(initialValue: Loader { try await api.get("/api/v1/status", as: [DeviceStatus].self) })
        // Gruppe/Stromkreis je Gerät (ändert sich nur bei Konfiguration)
        _infos = State(initialValue: Loader { try await api.get("/api/v1/devices", as: [DeviceInfo].self) })
        // Stromkreis-Baum; ältere EMS ohne /circuits liefern einen Fehler -> nur Funktionsansicht
        _circuits = State(initialValue: Loader { try await api.get("/api/v1/circuits", as: CircuitTree.self) })
    }

    var body: some View {
        ScreenList(onRefresh: refresh) {
            if circuits.data != nil {
                Picker("Ansicht", selection: $view) {
                    Text("Nach Funktion").tag("groups")
                    Text("Stromkreise").tag("circuits")
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 480)
                .fullRow(maxWidth: nil)
            }
            if view == "circuits", let tree = circuits.data {
                circuitList(tree)
            } else {
                groupList
            }
        }
        .polling(status, every: 10)
        .polling(infos, every: 60)
        .polling(circuits, every: 10)
    }

    private func refresh() async {
        async let a: Void = status.reload()
        async let b: Void = infos.reload()
        async let c: Void = circuits.reload()
        _ = await (a, b, c)
    }

    @ViewBuilder
    private var groupList: some View {
        let infoById = Dictionary((infos.data ?? []).map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let paths = circuits.data.map { DeviceGroups.circuitPaths($0.root) } ?? [:]
        let devices = status.data ?? []
        let groups = Dictionary(grouping: devices) { d in
            let info = infoById[d.id]
            return DeviceGroups.of(d.category, role: info?.role, vendor: d.vendor, effective: info?.effectiveGroup)
        }
        if let e = status.error { ErrorNote(e).fullRow(maxWidth: nil) }
        if status.data != nil && devices.isEmpty {
            Muted("Keine Geräte angelegt. Geräte richtest du im Web-Dashboard unter Einstellungen ein.").fullRow()
        }
        let shown = DeviceGroups.order.filter { groups[$0.key] != nil }
        ForEach(Array(shown.enumerated()), id: \.element.key) { index, group in
            let list = (groups[group.key] ?? []).sorted { $0.name.lowercased() < $1.name.lowercased() }
            if let section = group.section, index == 0 || shown[index - 1].section != section {
                Text(section).font(.headline).padding(.top, 6).fullRow(maxWidth: nil)
            }
            // Gruppe als Block: so viele Spalten breit, wie sie Geräte hat, kleine Gruppen stehen nebeneinander
            VStack(alignment: .leading, spacing: Adaptive.spacing) {
                Text(group.title).font(.subheadline).foregroundStyle(EmsColor.muted)
                CardGrid {
                    ForEach(list, id: \.id) { device in
                        let info = infoById[device.id]
                        let circuit = info?.circuitId.flatMap { paths[$0] }.map { p in p + (info?.phase.map { " · \($0)" } ?? "") }
                        DeviceCard(api: api, device: device, circuit: circuit,
                                   expanded: Binding(get: { expanded.contains(device.id) },
                                                     set: { if $0 { expanded.insert(device.id) } else { expanded.remove(device.id) } }),
                                   onChanged: { Task { await status.reload() } })
                    }
                }
            }
            .card(span: list.count)
        }
    }

    @ViewBuilder
    private func circuitList(_ tree: CircuitTree) -> some View {
        if tree.root.children.isEmpty {
            Muted("Noch keine Stromkreise angelegt. Unterverteilungen, Räume und Absicherungen richtest du im Web-Dashboard unter Einstellungen → Lastmanagement ein.").fullRow()
        }
        if !tree.events.isEmpty {
            SectionCard("Eingriffe des Lastmanagements") {
                ForEach(Array(tree.events.prefix(5).enumerated()), id: \.offset) { _, e in
                    Muted([e.at.map { Fmt.time($0) }, e.text].compactMap { $0 }.joined(separator: " "))
                }
            }
            .fullRow(maxWidth: nil)
        }
        // Jeder Zweig bleibt als Block zusammen, mehrere Zweige stehen in breiten Fenstern nebeneinander
        ForEach(Self.branches(tree.root)) { branch in
            VStack(spacing: Adaptive.spacing) {
                ForEach(branch.items, id: \.node.id) { item in
                    CircuitCard(node: item.node)
                        .padding(.leading, CGFloat(item.depth * 12))
                }
            }
            .card(weight: Double(branch.items.count))
        }
        if let age = tree.ageS { Muted("Stand vor \(Fmt.roundInt(age)) s · Regeltakt 10 s").fullRow() }
    }

    private struct Branch: Identifiable {
        let id: String
        var items: [(node: CircuitNode, depth: Int)]
    }

    /// Baum in Blöcke: an jeder Verzweigung beginnt für jeden Ast ein eigener Block.
    private static func branches(_ root: CircuitNode) -> [Branch] {
        var out: [Branch] = []
        func walk(_ node: CircuitNode, _ depth: Int, _ current: Branch?) {
            var branch = current ?? Branch(id: node.id, items: [])
            branch.items.append((node, depth))
            if node.children.count == 1 {
                walk(node.children[0], depth + 1, branch)
            } else {
                out.append(branch)
                node.children.forEach { walk($0, depth + 1, nil) }
            }
        }
        walk(root, 0, nil)
        return out
    }
}

private func fmtAmps(_ a: Double?) -> String { a.map { Fmt.fixed($0, 1) + " A" } ?? "–" }

private struct CircuitCard: View {
    let node: CircuitNode

    var body: some View {
        let live = node.live
        let color: Color = live.state == "ok" ? EmsColor.green
            : (live.state == "warn" ? EmsColor.amber : (live.state == "over" ? EmsColor.red : EmsColor.muted))
        SectionCard {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(node.name).font(.headline).lineLimit(2)
                    Text([node.isRoot ? nil : (DeviceGroups.kindLabels[node.kind] ?? node.kind),
                          DeviceGroups.stateLabels[live.state] ?? live.state].compactMap { $0 }.joined(separator: " · "))
                        .font(.caption).foregroundStyle(color)
                }
                Spacer()
                Text(Fmt.power(live.loadW) + (live.limitW.map { " / \(Fmt.power($0))" } ?? ""))
                    .font(.subheadline.weight(.semibold))
            }
            if let u = live.utilization {
                ProgressView(value: min(max(u, 0), 1)).tint(color)
            }
            if let currents = live.currentsA {
                let used = DeviceGroups.usedPhases(node)
                let parts = used.map { i in "L\(i + 1) \(fmtAmps(i < currents.count ? currents[i] : nil))" }
                    + (used.count == 3 ? live.unbalanceA.map { ["Schieflast \(fmtAmps($0))"] } ?? [] : [])
                Text(parts.joined(separator: "   ")).font(.caption)
            }
            let limit = DeviceGroups.limitText(node)
            let meta = [
                SupplyExplain.boundaryLabel(node.boundary),
                DeviceGroups.basisLabels[live.basis] ?? live.basis,
                live.unassignedW.flatMap { abs($0) >= 20 ? "nicht zugeordnet \(Fmt.power($0))" : nil },
                limit.isEmpty ? nil : limit,
                live.meterError,
            ].compactMap { $0 }
            Muted(meta.joined(separator: " · "))
            if let w = node.meterWarning { Muted(w) }
            ForEach(node.devices, id: \.id) { d in
                HStack {
                    Text(d.name).font(.subheadline).lineLimit(2)
                    Spacer()
                    let tags = [d.controllable ? "steuerbar" : nil, d.regulated ? "Ladeplanung" : nil, d.phase].compactMap { $0 }
                    if !tags.isEmpty {
                        Text(tags.joined(separator: " · ")).font(.caption2).foregroundStyle(EmsColor.muted)
                    }
                    Text(Fmt.power(d.powerW)).font(.subheadline)
                }
                if let i = d.intervention { Text(i).font(.caption2).foregroundStyle(EmsColor.amber) }
            }
        }
    }
}

private struct DeviceCard: View {
    @Environment(AppModel.self) private var model
    let api: EmsApi
    let device: DeviceStatus
    let circuit: String?
    @Binding var expanded: Bool
    let onChanged: () -> Void

    var body: some View {
        SectionCard {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { expanded.toggle() }
            } label: {
                HStack(spacing: 10) {
                    StatusDot(ok: device.online)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(device.name).font(.headline).lineLimit(2).multilineTextAlignment(.leading)
                            .foregroundStyle(EmsColor.onBackground)
                        Muted([device.vendor, device.online ? nil : "offline"].compactMap { $0 }.joined(separator: " · "))
                        if let circuit {
                            Text("⌁ \(circuit)").font(.caption2).foregroundStyle(EmsColor.muted).lineLimit(2)
                                .multilineTextAlignment(.leading)
                        }
                    }
                    Spacer()
                    Text(DeviceDetail.headline(device.detail, fmtPower: { Fmt.power($0) }, fmtPercent: { Fmt.percent($0) }))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(EmsColor.onBackground)
                    Image(systemName: expanded ? "chevron.up" : "chevron.down").foregroundStyle(EmsColor.muted)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if let e = device.error { ErrorNote(e) }

            switch device.category {
            case _ where model.readOnly: DeviceStateRows(device: device)
            case "switch": SwitchControls(api: api, device: device, onChanged: onChanged)
            case "wallbox": WallboxControls(api: api, device: device, onChanged: onChanged)
            case "battery": BatteryControls(api: api, device: device, onChanged: onChanged)
            default: EmptyView()
            }

            if expanded {
                Divider()
                if device.category == "heatpump" {
                    DeviceContactsSection(api: api, deviceId: device.id)
                    Divider()
                }
                let entries = device.detail.keys.sorted().compactMap { k in device.detail[k].flatMap(DeviceDetail.text).map { (k, $0) } }
                if entries.isEmpty { Muted("Keine Detailwerte") }
                ForEach(entries, id: \.0) { k, v in KeyValue(k, v) }
            }
        }
    }
}

/// Zustand statt Bedienung (Demo).
private struct DeviceStateRows: View {
    let device: DeviceStatus

    var body: some View {
        if device.category == "switch", let on = DeviceDetail.onOff(device.detail) {
            KeyValue("Schalter", on ? "eingeschaltet" : "ausgeschaltet")
        }
        if device.category == "wallbox" {
            if let released = DeviceDetail.wallboxReleased(device.detail) {
                KeyValue("Laden", released ? "freigegeben" : "gesperrt")
            }
            if let phases = DeviceDetail.wallboxPhases(device.detail) { KeyValue("Phasen", "\(phases)-phasig") }
            if let amps = device.detail.num("amp") { KeyValue("Ladestrom", "\(Fmt.roundInt(amps)) A") }
        }
    }
}

private struct SwitchControls: View {
    @Environment(AppModel.self) private var model
    let api: EmsApi
    let device: DeviceStatus
    let onChanged: () -> Void
    @State private var busy = false

    private func set(_ on: Bool) {
        busy = true
        let id = device.id
        model.run("„\(device.name)“ \(on ? "eingeschaltet" : "ausgeschaltet")", after: { busy = false; onChanged() }) {
            _ = try await api.sendRaw("POST", "/api/v1/devices/\(EmsApi.pathEnc(id))/\(on ? "turn_on" : "turn_off")")
        }
    }

    var body: some View {
        if let on = DeviceDetail.onOff(device.detail) {
            SwitchRow(label: on ? "Eingeschaltet" : "Ausgeschaltet", isOn: on, enabled: !busy && device.online) { set($0) }
        } else {
            HStack(spacing: 8) {
                Button("Einschalten") { set(true) }.buttonStyle(.borderedProminent).disabled(busy)
                Button("Ausschalten") { set(false) }.buttonStyle(.bordered).disabled(busy)
            }
        }
    }
}

private struct WallboxControls: View {
    @Environment(AppModel.self) private var model
    let api: EmsApi
    let device: DeviceStatus
    let onChanged: () -> Void
    @State private var busy = false
    @State private var target: Double?

    private func command(_ success: String, _ body: JSONObject) {
        busy = true
        let id = device.id
        model.run(success, after: { busy = false; onChanged() }) {
            _ = try await api.sendRaw("POST", "/api/v1/devices/\(EmsApi.pathEnc(id))/wallbox", body: body)
        }
    }

    var body: some View {
        let detail = device.detail
        let amps = detail.num("amp")
        let enabled = !busy && device.online
        let t = target ?? min(max(amps ?? 16, 6), 32)
        if let released = DeviceDetail.wallboxReleased(detail) {
            SwitchRow(label: released ? "Laden freigegeben" : "Laden gesperrt", isOn: released, enabled: enabled) { on in
                command(on ? "Laden freigegeben" : "Laden gesperrt", ["charge_release": .bool(on)])
            }
        }
        if let phases = DeviceDetail.wallboxPhases(detail) {
            Picker("Phasen", selection: Binding(get: { phases }, set: { p in
                if p != phases { command("\(p)-phasig", ["phases": .number(Double(p))]) }
            })) {
                Text("1-phasig").tag(1)
                Text("3-phasig").tag(3)
            }
            .pickerStyle(.segmented)
            .disabled(!enabled)
        }
        ValueSlider(label: "Ladestrom", valueText: "\(Fmt.roundInt(t)) A", value: t, range: 6...32, step: 1,
                    enabled: enabled) { target = $0 }
        if amps == nil || Fmt.roundInt(t) != Fmt.roundInt(amps ?? 0) {
            Button("Ladestrom setzen") {
                command("Ladestrom \(Fmt.roundInt(t)) A gesetzt", ["amps": .number(Double(Fmt.roundInt(t)))])
            }
            .buttonStyle(.borderedProminent)
            .disabled(!enabled)
        }
    }
}

private struct BatteryControls: View {
    @Environment(AppModel.self) private var model
    let api: EmsApi
    let device: DeviceStatus
    let onChanged: () -> Void
    @State private var confirm = false

    var body: some View {
        if device.detail["emergency_charge_available"]?.boolValue == true {
            Button("Notladung starten") { confirm = true }
                .buttonStyle(.bordered)
                .disabled(!device.online)
                .alert("Notladung starten?", isPresented: $confirm) {
                    Button("Starten") {
                        let id = device.id
                        model.run("Notladung gestartet", after: onChanged) {
                            _ = try await api.sendRaw("POST", "/api/v1/devices/\(EmsApi.pathEnc(id))/battery",
                                                      body: ["mode": .string("emergency_charge")])
                        }
                    }
                    Button("Abbrechen", role: .cancel) {}
                } message: {
                    Text("„\(device.name)“ wird aus dem Netz geladen, bis der Speicher voll ist.")
                }
        }
    }
}

/// Steuerkontakte einer Wärmepumpe (SG-Ready 1/2, §14a-/EVU-Sperre), bearbeiten nur für Admins.
/// Älteres EMS (404) blendet den Abschnitt aus.
private struct DeviceContactsSection: View {
    @Environment(AppModel.self) private var model
    let api: EmsApi
    let deviceId: String
    @State private var info: DeviceContactsInfo?
    @State private var contacts: JSONObject = [:]
    @State private var editing = false
    @State private var saving = false

    var body: some View {
        Group {
            if let data = info, data.supported {
                content(data)
            }
        }
        .task(id: deviceId) {
            info = try? await api.get("/api/v1/devices/\(EmsApi.pathEnc(deviceId))/contacts", as: DeviceContactsInfo.self)
            contacts = info?.contacts ?? [:]
        }
    }

    @ViewBuilder
    private func content(_ data: DeviceContactsInfo) -> some View {
        let names = Dictionary(data.relays.map { ($0.value, $0.label) }, uniquingKeysWith: { a, _ in a })
        VStack(alignment: .leading, spacing: 6) {
            Text("Steuerkontakte").font(.subheadline.weight(.semibold))
            if !editing {
                let set = data.fields.filter { $0.type == "device" && PriceControls.str(contacts, $0.key) != nil }
                if set.isEmpty {
                    Muted("Keine Relais eingetragen. Damit steuert das EMS die Wärmepumpe per SG-Ready und sperrt sie bei §14a.")
                }
                ForEach(set, id: \.key) { f in
                    KeyValue(f.label, PriceControls.str(contacts, f.key).flatMap { names[$0] } ?? "–")
                }
                if api.isAdmin {
                    Button("Steuerkontakte einstellen") { editing = true }.buttonStyle(.bordered)
                }
            } else {
                Muted("Welches Relais (z. B. Shelly) hängt an welcher Klemme der Wärmepumpe?")
                ForEach(data.fields.filter { DeviceContacts.visible($0, contacts) }, id: \.key) { f in
                    if f.type == "bool" {
                        SwitchRow(label: f.label, isOn: PriceControls.bool(contacts, f.key) == true) {
                            contacts = PriceControls.withValue(contacts, f.key, .bool($0))
                        }
                    } else {
                        let opts = DeviceContacts.options(f, data)
                        let cur = PriceControls.str(contacts, f.key) ?? f.default?.stringValue ?? ""
                        PickerRow(label: f.label, current: opts.first { $0.value == cur }?.label ?? "–", options: opts,
                                  optionLabel: { $0.label }) { o in
                            contacts = PriceControls.withValue(contacts, f.key, o.value.isEmpty ? .null : .string(o.value))
                        }
                    }
                    if let help = f.help { Muted(help) }
                }
                HStack {
                    Spacer()
                    Button("Abbrechen") {
                        contacts = data.contacts
                        editing = false
                    }
                    Button("Speichern", action: save)
                        .buttonStyle(.borderedProminent)
                        .disabled(saving)
                }
            }
        }
    }

    private func save() {
        saving = true
        let body = DeviceContacts.putBody(contacts)
        let id = deviceId
        model.run("Steuerkontakte gespeichert.", after: { saving = false }) {
            let raw = try await api.sendRaw("PUT", "/api/v1/devices/\(EmsApi.pathEnc(id))/contacts", body: body)
            let saved = try EmsApi.decoder.decode(DeviceContactsInfo.self, from: raw)
            info = saved
            contacts = saved.contacts
            editing = false
        }
    }
}
