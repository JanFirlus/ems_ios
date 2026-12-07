import Foundation

/// Geräte nach Funktion fürs EMS (wie das Web-Dashboard, ems-stack PR #30): Quellen (PV, Speicher,
/// Netz), dann steuerbare und nicht steuerbare Großverbraucher, Rest unter "Messwerte & Sonstiges".
public struct DeviceGroup: Equatable, Sendable {
    public let key: String
    public let title: String
    public let section: String?
}

public enum DeviceGroups {
    public static let order = [
        DeviceGroup(key: "pv", title: "PV", section: "Quellen"),
        DeviceGroup(key: "battery", title: "Speicher", section: "Quellen"),
        DeviceGroup(key: "grid", title: "Netz", section: "Quellen"),
        DeviceGroup(key: "controllable", title: "Steuerbare Großverbraucher", section: "Verbraucher"),
        DeviceGroup(key: "large", title: "Großverbraucher", section: "Verbraucher"),
        DeviceGroup(key: "other", title: "Messwerte & Sonstiges", section: nil),
    ]

    /// Gruppe vom Server, sonst gleiche Herleitung wie im Backend (ältere EMS-Versionen).
    public static func of(_ category: String, role: String? = nil, vendor: String? = nil, effective: String? = nil) -> String {
        if let effective, order.contains(where: { $0.key == effective }) { return effective }
        if category == "battery" || role == "battery_power" || role == "battery_soc" { return "battery" }
        if role == "pv_production" || vendor == "forecast_solar" { return "pv" }
        if category == "grid_control" || role?.hasPrefix("grid_") == true { return "grid" }
        if ["wallbox", "heatpump", "switch"].contains(category) { return "controllable" }
        if let role, ["heatpump_power", "water_heater_power", "consumer"].contains(role) { return "large" }
        return "other"
    }

    /// Stromkreis-Pfad je Knoten-ID, z. B. "EG › Küche" (ohne Netzanschluss).
    public static func circuitPaths(_ root: CircuitNode) -> [String: String] {
        var out: [String: String] = [:]
        func walk(_ node: CircuitNode, _ path: [String]) {
            let here = node.isRoot ? path : path + [node.name]
            if !node.isRoot { out[node.id] = here.joined(separator: " › ") }
            node.children.forEach { walk($0, here) }
        }
        walk(root, [])
        return out
    }

    /// Baum in Anzeige-Reihenfolge mit Tiefe (Wurzel = 0).
    public static func flatten(_ root: CircuitNode) -> [(node: CircuitNode, depth: Int)] {
        var out: [(node: CircuitNode, depth: Int)] = []
        func walk(_ node: CircuitNode, _ depth: Int) {
            out.append((node, depth))
            node.children.forEach { walk($0, depth + 1) }
        }
        walk(root, 0)
        return out
    }

    public static let kindLabels = [
        "grid": "Netzanschluss", "distribution": "Unterverteilung", "floor": "Etage / Bereich",
        "room": "Raum", "circuit": "Stromkreis",
    ]
    public static let stateLabels = [
        "ok": "im Rahmen", "warn": "knapp", "over": "überlastet", "unknown": "unbekannt", "unlimited": "ohne Grenze",
    ]
    public static let basisLabels = [
        "meter": "gemessen", "sum": "Summe der Geräte", "partial": "Summe, teils unbekannt", "unknown": "keine Messung",
    ]

    /// Absicherung/Grenzen kurz, z. B. "16 A 1-ph L2 · Schieflast ≤ 10 A".
    public static func limitText(_ n: CircuitNode) -> String {
        var parts: [String] = []
        if let f = n.fuseAmps {
            parts.append("\(Fmt.plain(f)) A " + (n.phases == 1 ? "1-ph" + (n.phase.map { " \($0)" } ?? "") : "3-ph"))
        }
        if let l = n.limitW { parts.append("max. \(Fmt.plain(l)) W") }
        if let u = n.maxUnbalanceA { parts.append("Schieflast ≤ \(Fmt.plain(u)) A") }
        if !n.enforce && !parts.isEmpty { parts.append("nur Überwachung") }
        return parts.joined(separator: " · ")
    }

    /// Genutzte Phasen-Indizes eines Knotens (1-phasig: seine Phase, sonst alle).
    public static func usedPhases(_ n: CircuitNode) -> [Int] {
        guard n.phases == 1 else { return [0, 1, 2] }
        return [max(["L1", "L2", "L3"].firstIndex(of: n.phase ?? "L1") ?? -1, 0)]
    }
}
