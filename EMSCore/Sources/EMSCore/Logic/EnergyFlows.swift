import Foundation

/// Tönung des Zustandssatzes über dem Energiefluss (wie das Status-Banner im Web-Dashboard).
public enum FlowTone: Sendable { case neutral, good, warn }

public struct FlowSummary: Equatable, Sendable {
    public let tone: FlowTone
    public let title: String
    public let text: String
}

/// Aktive Flüsse zwischen den Knoten des Diagramms in W (immer positiv), nil = steht oder unbekannt.
/// Das Haus ist der Knotenpunkt, alle Flüsse laufen dort hin oder von dort weg.
public struct FlowLinks: Equatable, Sendable {
    public var pvToHouse: Double? = nil
    public var gridToHouse: Double? = nil
    public var houseToGrid: Double? = nil
    public var houseToBattery: Double? = nil
    public var batteryToHouse: Double? = nil

    public init(pvToHouse: Double? = nil, gridToHouse: Double? = nil, houseToGrid: Double? = nil,
                houseToBattery: Double? = nil, batteryToHouse: Double? = nil) {
        self.pvToHouse = pvToHouse
        self.gridToHouse = gridToHouse
        self.houseToGrid = houseToGrid
        self.houseToBattery = houseToBattery
        self.batteryToHouse = batteryToHouse
    }
}

/// Auswertung von /api/v1/energyflow/status, gleiche Regeln wie ems-stack app/static/app.js
/// (FLOW_NOISE_W, gridNetW, describeEnergyState), damit App und Web dasselbe sagen.
public enum EnergyFlows {
    /// Darunter gilt ein Fluss als "steht" (Messrauschen).
    public static let noiseW = 30.0
    /// Grenze, ab der hoher Netzbezug als Warnung getönt wird.
    public static let highImportW = 4000.0

    /// Netz als eine vorzeichenbehaftete Größe: + Bezug, − Einspeisung, nil = unbekannt.
    public static func gridNetW(_ f: EnergyFlow) -> Double? {
        if f.gridImportW == nil && f.gridExportW == nil { return nil }
        return (f.gridImportW ?? 0) - (f.gridExportW ?? 0)
    }

    public static func hasValues(_ f: EnergyFlow) -> Bool {
        [f.pvProductionW, f.houseConsumptionW, f.gridImportW, f.gridExportW, f.batteryPowerW, f.batterySocPercent]
            .contains { $0 != nil }
    }

    public static func links(_ f: EnergyFlow) -> FlowLinks {
        func on(_ v: Double?) -> Double? { v.flatMap { $0 > noiseW ? $0 : nil } }
        let grid = gridNetW(f)
        let battery = f.batteryPowerW
        return FlowLinks(
            pvToHouse: on(f.pvProductionW),
            gridToHouse: on(grid),
            houseToGrid: grid.flatMap { on(-$0) },
            houseToBattery: on(battery),
            batteryToHouse: battery.flatMap { on(-$0) })
    }

    /// Ein Satz, der den Energiezustand erklärt – statt nur Zahlen.
    public static func describe(_ f: EnergyFlow, _ fmt: (Double) -> String) -> FlowSummary {
        let pv = f.pvProductionW
        let grid = gridNetW(f)
        let battery = f.batteryPowerW
        let house = f.houseConsumptionW
        if pv == nil && grid == nil && house == nil && battery == nil {
            return FlowSummary(tone: .neutral, title: "Noch keine Live-Werte",
                               text: "Den Rollen PV, Haus und Netz ist kein Gerät zugeordnet oder sie liefern gerade nichts.")
        }
        let tone: FlowTone
        let title: String
        if let grid, grid < -noiseW {
            tone = .good
            title = "Überschuss: \(fmt(-grid)) gehen ins Netz"
        } else if let grid, grid > noiseW {
            if let pv, pv > noiseW, let house, house != 0 {
                let share = min(max(Fmt.roundInt((1 - grid / house) * 100), 0), 100)
                title = "\(share) % des Verbrauchs aus eigener Energie, \(fmt(grid)) aus dem Netz"
            } else {
                title = "Das Haus bezieht \(fmt(grid)) aus dem Netz"
            }
            tone = grid > highImportW ? .warn : .neutral
        } else {
            tone = .good
            title = "Das Haus versorgt sich gerade selbst"
        }
        var parts: [String] = []
        if let pv { parts.append(pv > noiseW ? "PV erzeugt \(fmt(pv))" : "PV liefert gerade nichts") }
        if let b = battery, b > noiseW {
            parts.append("Akku lädt mit \(fmt(b))")
        } else if let b = battery, b < -noiseW {
            parts.append("Akku entlädt mit \(fmt(-b))")
        }
        if let soc = f.batterySocPercent { parts.append("Akkustand \(Fmt.roundInt(soc)) %") }
        if let house { parts.append("Verbrauch \(fmt(house))") }
        return FlowSummary(tone: tone, title: title, text: parts.joined(separator: " · "))
    }
}
