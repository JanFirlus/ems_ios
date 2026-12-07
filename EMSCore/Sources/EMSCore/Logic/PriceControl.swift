import Foundation

/// Zustand einer Regel für die Anzeige (aus rule["decision"]).
public struct PriceDecision: Equatable, Sendable {
    public let active: Bool
    public let stateLabel: String?
    public let reason: String
    public let windows: [(String, String)]
    public let needKwh: Double?
    public let plannedKwh: Double?

    public static func == (a: PriceDecision, b: PriceDecision) -> Bool {
        a.active == b.active && a.stateLabel == b.stateLabel && a.reason == b.reason &&
            a.windows.elementsEqual(b.windows, by: { $0 == $1 }) && a.needKwh == b.needKwh && a.plannedKwh == b.plannedKwh
    }
}

/// "Günstige Zeiten nutzen": GET/PUT /api/v1/price-control (ems-stack app/core/price_control.py).
/// Die App kennt keine Steuerarten – Felder kommen aus methods[].fields, Regeln bleiben JSONObject
/// (unbekannte Felder bleiben erhalten).
public enum PriceControls {
    public static let feature = "price_control"

    public static func str(_ rule: JSONObject, _ key: String) -> String? {
        guard let v = rule[key], v != .null else { return nil }
        switch v {
        case .object, .array: return nil
        default: return v.stringValue
        }
    }

    public static func num(_ rule: JSONObject, _ key: String) -> Double? { rule[key]?.doubleValue }

    public static func bool(_ rule: JSONObject, _ key: String) -> Bool? { rule[key]?.boolValue }

    public static func method(_ data: PriceControl, _ id: String?) -> PriceMethod? { data.methods.first { $0.id == id } }

    public static func device(_ data: PriceControl, _ id: String?) -> PriceDevice? { data.devices.first { $0.deviceId == id } }

    /// Feld beim gewählten Gerät sinnvoll? (z. B. Entladesperre nur bei Speichern mit "idle")
    public static func visible(_ field: PriceField, _ device: PriceDevice?) -> Bool {
        if field.hiddenIf == "sg_contacts" && device?.sgContacts == true { return false }
        guard let modes = field.modes, let has = device?.batteryModes else { return true }
        return modes.contains { has.contains($0) }
    }

    /// Auswahl für Felder vom Typ select/device/contact.
    public static func options(_ field: PriceField, _ data: PriceControl, _ rule: JSONObject) -> [PriceOption] {
        switch field.type {
        case "select":
            return field.options
        case "contact":
            return (device(data, str(rule, "device_id"))?.contacts ?? []).map { PriceOption(value: $0, label: $0) }
        case "device":
            let own = str(rule, "device_id")
            return data.devices
                .filter { d in d.deviceId != own && (field.methods.map { ms in ms.contains { d.methods.contains($0) } } ?? true) }
                .map { PriceOption(value: $0.deviceId, label: $0.name) }
        default:
            return []
        }
    }

    /// Wert eines Felds als Text fürs Formular (Zahl mit Komma).
    public static func text(_ rule: JSONObject, _ field: PriceField) -> String {
        var raw = rule[field.key]
        if raw == nil || raw == .null { raw = field.default }
        guard let raw, raw != .null, raw.objectValue == nil, raw.arrayValue == nil else { return "" }
        if field.type == "number" {
            guard let d = raw.doubleValue else { return raw.stringValue ?? "" }
            let s = (d.rounded(.down) == d && abs(d) < 1e9) ? String(Int64(d)) : String(d)
            return s.replacingOccurrences(of: ".", with: ",")
        }
        return raw.stringValue ?? ""
    }

    public static func checked(_ rule: JSONObject, _ field: PriceField) -> Bool {
        bool(rule, field.key) ?? field.default?.boolValue ?? false
    }

    /// Formular-Eingabe in den JSON-Wert der Regel. Leere Zahl = null.
    public static func parse(_ field: PriceField, _ input: String) -> JSONValue {
        let t = input.trimmed
        if field.type == "number" {
            guard !t.isEmpty, let d = Double(t.replacingOccurrences(of: ",", with: ".")) else { return .null }
            return .number(d)
        }
        return t.isEmpty ? .null : .string(t)
    }

    public static func withValue(_ rule: JSONObject, _ key: String, _ value: JSONValue) -> JSONObject {
        var out = rule
        out[key] = value
        return out
    }

    /// Neue Regel für das erste noch freie Gerät, nil = alle belegt.
    public static func newRule(_ data: PriceControl, _ rules: [JSONObject]) -> JSONObject? {
        let used = Set(rules.flatMap { [str($0, "device_id"), str($0, "device_b")].compactMap { $0 } })
        guard let dev = data.devices.first(where: { !used.contains($0.deviceId) }) else { return nil }
        return forDevice(data, dev, ["enabled": .bool(true)])
    }

    /// Regel auf ein (anderes) Gerät umstellen: Steuerart passend wählen, Kontakt/Kontakt 2 vorbelegen.
    public static func forDevice(_ data: PriceControl, _ dev: PriceDevice, _ rule: JSONObject) -> JSONObject {
        let current = str(rule, "method")
        let method = (current.map { dev.methods.contains($0) } ?? false) ? current : dev.methods.first
        let out = withValue(withValue(rule, "device_id", .string(dev.deviceId)), "method", method.map { .string($0) } ?? .null)
        return prefill(data, out)
    }

    /// Pflicht-Auswahlfelder ohne Wert mit der ersten Option belegen.
    public static func prefill(_ data: PriceControl, _ rule: JSONObject) -> JSONObject {
        var out = rule
        let dev = device(data, str(rule, "device_id"))
        let fields = (method(data, str(rule, "method"))?.fields ?? [])
            .filter { ["select", "device", "contact"].contains($0.type) && visible($0, dev) }
        for f in fields {
            let opts = options(f, data, out)
            let cur = str(out, f.key)
            if cur == nil || !opts.contains(where: { $0.value == cur }) {
                let def = f.default?.stringValue
                let pick = (def.map { d in opts.contains { $0.value == d } } ?? false) ? def : opts.first?.value
                out = withValue(out, f.key, pick.map { .string($0) } ?? .null)
            }
        }
        return out
    }

    /// Body für PUT: nur sichtbare Felder der Steuerart + Grundfelder, ohne Anzeige-Werte.
    public static func putBody(_ data: PriceControl, _ rules: [JSONObject]) -> JSONObject {
        let list = rules.map { rule -> JSONValue in
            let dev = device(data, str(rule, "device_id"))
            let keys = Set(["device_id", "method", "enabled"] +
                (method(data, str(rule, "method"))?.fields ?? []).filter { visible($0, dev) }.map(\.key))
            return .object(rule.filter { keys.contains($0.key) })
        }
        return ["rules": .array(list)]
    }

    public static func decision(_ rule: JSONObject) -> PriceDecision? {
        guard let d = rule["decision"]?.objectValue else { return nil }
        let windows = (d["windows"]?.arrayValue ?? []).compactMap { w -> (String, String)? in
            guard let o = w.objectValue, let s = str(o, "start"), let e = str(o, "end") else { return nil }
            return (s, e)
        }
        return PriceDecision(active: bool(d, "active") ?? false, stateLabel: str(d, "state_label"),
                             reason: str(d, "reason") ?? "", windows: windows,
                             needKwh: num(d, "need_kwh"), plannedKwh: num(d, "planned_kwh"))
    }
}

/// Steuerkontakte einer Wärmepumpe: GET/PUT /api/v1/devices/{id}/contacts (ems-stack app/core/device_contacts.py).
public enum DeviceContacts {
    /// Feld gerade sinnvoll? Sperr-Art nur mit Sperr-Relais, SG-Sperre nur ohne Sperr-Relais mit beiden SG-Kontakten.
    public static func visible(_ field: PriceField, _ c: JSONObject) -> Bool {
        switch field.key {
        case "lock_when": return PriceControls.str(c, "lock") != nil
        case "lock_via_sg":
            return PriceControls.str(c, "lock") == nil && PriceControls.str(c, "sg_ready_1") != nil &&
                PriceControls.str(c, "sg_ready_2") != nil
        default: return true
        }
    }

    public static func options(_ field: PriceField, _ info: DeviceContactsInfo) -> [PriceOption] {
        field.type == "device" ? [PriceOption(value: "", label: "– kein Relais –")] + info.relays : field.options
    }

    public static func putBody(_ c: JSONObject) -> JSONObject { ["contacts": .object(c)] }
}
