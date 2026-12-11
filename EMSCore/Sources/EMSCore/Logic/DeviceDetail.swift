import Foundation

/// Auswertung der (adapterabhängigen) Detailwerte eines Geräts, wie im Web-Dashboard
/// (extractPowerW / extractOnOff in DevicesScreen.kt der Android-App).
public enum DeviceDetail {
    static let powerKeys = ["power", "apower", "current_power_w", "power_w", "leistung"]

    public static func powerW(_ detail: JSONObject) -> Double? {
        for key in powerKeys { if let v = detail.num(key) { return v } }
        guard let state = detail.str("state").flatMap({ Double($0) }) else { return nil }
        switch detail.str("unit_of_measurement")?.trimmed.lowercased() {
        case "w": return state
        case "kw": return state * 1000
        default: return nil
        }
    }

    public static func soc(_ detail: JSONObject) -> Double? { detail.num("soc_percent") ?? detail.num("soc") }

    public static func stateText(_ detail: JSONObject) -> String? {
        guard let state = detail.str("state"), state.nonBlank != nil else { return nil }
        guard let unit = detail.str("unit_of_measurement"), unit.nonBlank != nil else { return state }
        return "\(state) \(unit)"
    }

    /// Schaltzustand: Shelly Gen2+ (output), Gen1 (ison), sonst state on/off; nil = unbekannt.
    public static func onOff(_ detail: JSONObject) -> Bool? {
        if let v = detail["output"]?.boolValue { return v }
        if let v = detail["ison"]?.boolValue { return v }
        switch detail["state"]?.stringValue {
        case "on": return true
        case "off": return false
        default: return nil
        }
    }

    /// Wert für die Detailliste: Primitive als Text, kurze Listen aus Primitiven mit Komma.
    public static func text(_ v: JSONValue) -> String? {
        switch v {
        case .null, .object: return nil
        case .array(let a):
            guard a.count <= 6 else { return nil }
            let parts = a.compactMap { x -> String? in
                if case .array = x { return nil }
                if case .object = x { return nil }
                return x == .null ? "null" : x.stringValue
            }
            return parts.count == a.count ? parts.joined(separator: ", ") : nil
        default: return v.stringValue
        }
    }

    /// Text in der Kopfzeile einer Gerätekarte.
    public static func headline(_ detail: JSONObject, fmtPower: (Double) -> String, fmtPercent: (Double) -> String) -> String {
        let power = powerW(detail)
        let s = soc(detail)
        if let power, let s { return "\(fmtPercent(s)) · \(fmtPower(power))" }
        if let power { return fmtPower(power) }
        if let s { return fmtPercent(s) }
        return stateText(detail) ?? ""
    }

    /// Wallbox (go-e u. a.): Freigabe aus frc (1 = gesperrt) oder alw/charge_release.
    public static func wallboxReleased(_ detail: JSONObject) -> Bool? {
        if let frc = detail.num("frc") { return Int(frc) != 1 }
        return detail["alw"]?.boolValue ?? detail["charge_release"]?.boolValue
    }

    /// Phasenumschaltung (psm 2 = 3-phasig), nil = nicht verfügbar.
    public static func wallboxPhases(_ detail: JSONObject) -> Int? {
        detail.num("psm").map { Int($0) == 2 ? 3 : 1 }
    }
}
