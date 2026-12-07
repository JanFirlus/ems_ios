import Foundation

/// Ein Formularfeld der Quellen-Einstellung. kind: text | number | bool | select | password
public struct Grid14aField: Equatable, Sendable {
    public let key: String
    public let label: String
    public var kind: String = "text"
    public var options: [(String, String)] = []
    public var help: String? = nil
    public var placeholder: String? = nil
    public var `default`: String = ""

    public static func == (a: Grid14aField, b: Grid14aField) -> Bool {
        a.key == b.key && a.label == b.label && a.kind == b.kind && a.help == b.help &&
            a.placeholder == b.placeholder && a.default == b.default && a.options.elementsEqual(b.options, by: { $0 == $1 })
    }
}

/// §14a-Steuerung (EMS app/core/grid_signal.py): Texte, Formular der Signalquelle, Request-Bodies.
public enum Grid14a {
    private static func kw(_ w: Double?) -> String { w.map { Fmt.fixed($0 / 1000, 1) + " kW" } ?? "–" }

    public static let typeHelp = [
        "none": "Keine Steuerbox angeschlossen. Nur Test-Begrenzungen wirken.",
        "eebus": "Steuerbox per EEBUS (LPC). Kopplung in der Weboberfläche unter Einstellungen → §14a / Steuerbox.",
        "gpio": "Kontakt der Steuerbox am GPIO des Raspberry Pi (gegen GND, Pull-up).",
        "shelly": "Kontakt der Steuerbox an einem Shelly-Eingang (Gen1 und Gen2+).",
        "modbus": "Coil, Discrete Input oder Register eines Modbus-TCP-Geräts.",
        "mqtt": "Schaltzustand oder Leistungsvorgabe auf einem MQTT-Topic.",
        "http": "Schaltzustand oder Leistungsvorgabe als JSON von einer URL.",
        "ha": "Entity aus Home Assistant. Optional und nicht empfohlen: §14a hängt dann an Home Assistant. Zum Ausprobieren die Test-Begrenzung nehmen.",
    ]

    /// Kopfzeile für Übersicht/Laden; nil = keine Begrenzung.
    public static func headline(_ active: Bool, _ state: String?, _ limitW: Double?, _ testActive: Bool, _ sourceLabel: String?) -> String? {
        guard active else { return nil }
        let limit = kw(limitW)
        if testActive { return "§14a TEST: max. \(limit) (keine Vorgabe des Netzbetreibers)" }
        let src = sourceLabel.flatMap { $0.nonBlank }.map { " · Quelle: \($0)" } ?? ""
        switch state {
        case "failsafe", "unknown": return "§14a Failsafe (Signal verloren): max. \(limit)\(src)"
        default: return "§14a: Netzbetreiber begrenzt auf \(limit)\(src)"
        }
    }

    public static func stateText(_ state: String?) -> String {
        switch state {
        case "limited": return "begrenzt"
        case "failsafe": return "Failsafe"
        case "unknown": return "Zustand unbekannt, Failsafe gilt"
        case "inactive": return "keine Begrenzung"
        default: return state ?? "–"
        }
    }

    public static func signalLine(_ sig: Grid14aSignal?) -> String? {
        guard let sig, let state = sig.state else { return nil }
        var s = "Signal: " + stateText(state)
        if let d = sig.detail { s += " (\(d))" }
        if let e = sig.error { s += " · Fehler: \(e)" }
        return s
    }

    public static func testLine(_ t: Grid14aTestRun?) -> String? {
        guard let t else { return nil }
        let rest = t.remainingS.map { s in s >= 3600 ? "\(s / 3600) h \((s % 3600) / 60) min" : "\((s + 59) / 60) min" } ?? "–"
        let what = t.mode == "ha" ? ", folgt \(t.entityId ?? "null")" : ""
        return "Test läuft: \(kw(t.limitW))\(what), noch \(rest)" + (t.by.map { " (gestartet von \($0))" } ?? "")
    }

    private static func valueCapable(_ type: String) -> Bool { ["modbus", "mqtt", "http", "ha"].contains(type) }

    public static func fields(_ type: String, _ valueMode: String?, _ minimumW: Double) -> [Grid14aField] {
        var out: [Grid14aField] = []
        func f(_ key: String, _ label: String, _ kind: String = "text", _ options: [(String, String)] = [],
               help: String? = nil, placeholder: String? = nil, def: String = "") {
            out.append(Grid14aField(key: key, label: label, kind: kind, options: options, help: help,
                                    placeholder: placeholder, default: def))
        }
        switch type {
        case "gpio":
            f("chip", "GPIO-Chip", def: "gpiochip0")
            f("line", "GPIO-Nummer (BCM)", "number")
            f("bias", "Pull-Widerstand", "select",
              [("pull_up", "Pull-up (gegen GND)"), ("pull_down", "Pull-down (gegen 3,3 V)"), ("none", "keiner")], def: "pull_up")
        case "shelly":
            f("host", "IP-Adresse", placeholder: "192.168.1.30")
            f("input_id", "Eingang", "number", help: "Erster Eingang = 0", def: "0")
            f("password", "Passwort (falls gesetzt)", "password")
        case "modbus":
            f("host", "IP-Adresse")
            f("port", "Port", "number", def: "502")
            f("unit_id", "Unit-ID", "number", def: "1")
            f("register", "Datenpunkt", "select", [("discrete", "Discrete Input"), ("coil", "Coil"),
                                                     ("holding", "Holding-Register"), ("input", "Input-Register")], def: "discrete")
            f("address", "Adresse", "number", def: "0")
        case "mqtt":
            f("topic", "Topic", placeholder: "steuerbox/14a")
            f("json_path", "JSON-Pfad (optional)")
            f("max_age_s", "Nachricht spätestens alle (s)", "number", help: "0 = keine Prüfung", def: "0")
        case "http":
            f("url", "URL", placeholder: "http://192.168.1.40/status")
            f("json_path", "JSON-Pfad (optional)")
        case "ha":
            f("entity_id", "Entity", placeholder: "binary_sensor.steuerbox")
        default:
            return []
        }
        let power = valueCapable(type) && valueMode == "power"
        if valueCapable(type) {
            f("value_mode", "Die Quelle liefert", "select", [("switch", "an/aus"), ("power", "Leistungsvorgabe")], def: "switch")
        }
        if power {
            f("unit", "Einheit", "select", [("W", "W"), ("kW", "kW")], help: "0, leer oder „off“ = keine Begrenzung", def: "W")
        } else {
            f("limit_w", "Leistung bei aktivem Signal (W)", "number", help: "Leer = Mindestleistung \(kw(minimumW))")
            f("invert", "Öffner (offen = Begrenzung)", "bool", help: "Bei Drahtbruch begrenzt das EMS dann sicher.")
        }
        f("failsafe_w", "Failsafe-Leistung (W)", "number", help: "Bei Signalverlust. Leer = Mindestleistung \(kw(minimumW))")
        f("grace_s", "Signalverlust nach (s)", "number", def: "30")
        return out
    }

    /// Startwerte aus der gespeicherten Konfiguration (nur, wenn der Typ passt).
    public static func prefill(_ type: String, _ config: JSONObject?, _ minimumW: Double) -> [String: String] {
        let cfg = (config?["type"]?.stringValue == type) ? config : nil
        let mode = cfg?["value_mode"]?.stringValue
        var out: [String: String] = [:]
        for f in fields(type, mode, minimumW) {
            switch cfg?[f.key] {
            case nil, .some(.null): out[f.key] = f.default
            case .some(.object), .some(.array): out[f.key] = cfg![f.key]!.jsonText
            case .some(let v): out[f.key] = v.stringValue ?? ""
            }
        }
        return out
    }

    /// PUT/POST-Body für /grid14a/source bzw. /check.
    public static func body(_ type: String, _ values: [String: String], _ minimumW: Double) -> JSONObject {
        var map: JSONObject = ["type": .string(type)]
        for f in fields(type, values["value_mode"], minimumW) {
            let raw = values[f.key]?.trimmed ?? ""
            switch f.kind {
            case "bool":
                map[f.key] = .bool(raw == "true")
            case "number":
                if let d = Double(raw.replacingOccurrences(of: ",", with: ".")) { map[f.key] = .number(d) }
            default:
                if !raw.isEmpty { map[f.key] = .string(raw) }
            }
        }
        return map
    }

    public static func testBody(_ mode: String, _ limit: String, _ minutes: String, _ entity: String) -> JSONObject {
        var map: JSONObject = ["mode": .string(mode)]
        if let l = Double(limit.replacingOccurrences(of: ",", with: ".")) { map["limit_w"] = .number(l) }
        map["minutes"] = .number(Double(Int(minutes) ?? 30))
        if entity.nonBlank != nil { map["entity_id"] = .string(entity.trimmed) }
        return map
    }

    public static func checkText(_ result: JSONObject) -> (ok: Bool, text: String) {
        let ok = result["ok"]?.boolValue == true
        let src = result.str("source") ?? ""
        if ok {
            let active = result["active"]?.boolValue == true
            let limit = result["limit_w"]?.doubleValue
            return (true, "\(src): \(result.str("text") ?? "")" + (active ? " → Begrenzung \(kw(limit))" : ""))
        }
        return (false, "\(src): \(result.str("error") ?? "Fehler")")
    }
}
