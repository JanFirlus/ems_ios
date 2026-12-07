import Foundation

/// Zeitraum der Energie-Bilanz, wie ?period= von GET /api/v1/energy/summary.
public enum EnergyPeriod: String, CaseIterable, Sendable {
    case day, month, year

    public var api: String { rawValue }
    public var label: String {
        switch self {
        case .day: return "Tag"
        case .month: return "Monat"
        case .year: return "Jahr"
        }
    }
}

/// Energiefluss-Sankey der Energie-Ansicht (ems-stack app/static/energy.js renderSankey):
/// Quellen links (PV, Akku, Netzbezug), Senken rechts (Haus, Wärmepumpe, Warmwasser, Laden,
/// Akku laden, Einspeisung). Reine Geometrie ohne SwiftUI, damit testbar.
public enum EnergySankey {
    public static let sources = ["pv", "battery", "grid"]
    /// Senken, die zum Verbrauch zählen (Rest = Haus), wie CONSUMPTION_SINKS im EMS.
    public static let consumptionTargets = ["home", "heatpump", "water_heater", "loadpoint"]

    public static let sourceLabels = ["pv": "PV", "grid": "Netzbezug", "battery": "Akku"]
    public static let targetLabels = [
        "home": "Haus", "heatpump": "Heizung", "water_heater": "Warmwasser",
        "loadpoint": "Laden", "battery": "Akku laden", "grid": "Einspeisung",
    ]

    /// Id für Energie, die keinem Gerät zuzuordnen ist (ems-stack energy_devices.py).
    public static let unassigned = "unassigned"

    public struct Node: Equatable, Sendable {
        public let key: String, label: String, kwh: Double, y: Double, h: Double, labelCy: Double
    }

    public struct Link: Equatable, Sendable {
        public let source: String, target: String, kwh: Double, y0: Double, y1: Double, h: Double
    }

    /// Endverbraucher (dritte Spalte). parent = Senke davor. pass = Senke ohne Aufteilung läuft
    /// durch (Haus, Akku, Einspeisung), unassigned = Rest ohne Gerät.
    public struct DeviceNode: Equatable, Sendable {
        public let key: String, parent: String, label: String, kwh: Double
        public let y: Double, h: Double, labelCy: Double, pass: Bool, unassigned: Bool
    }

    public struct DeviceLink: Equatable, Sendable {
        public let parent: String, device: String, kwh: Double, y0: Double, y1: Double, h: Double, pass: Bool
    }

    /// right = Senken (mittlere Spalte, sobald devices gefüllt ist), split = Senken, die auf
    /// Geräte aufgeteilt sind (dort steht die Beschriftung in der Mitte).
    public struct Layout: Equatable, Sendable {
        public let left: [Node]
        public let right: [Node]
        public let links: [Link]
        public let totalKwh: Double
        public var devices: [DeviceNode] = []
        public var deviceLinks: [DeviceLink] = []
        public var split: Set<String> = []
    }

    /// Endverbraucher nur zeigen, wenn wenigstens ein Gerät zugeordnet ist.
    public static func usableBreakdown(_ breakdown: [String: [EnergyDeviceKwh]]) -> [String: [EnergyDeviceKwh]] {
        breakdown.values.contains { $0.contains { $0.id != unassigned && $0.kwh > 0 } } ? breakdown : [:]
    }

    private static func distinct(_ xs: [String]) -> [String] {
        var seen = Set<String>()
        return xs.filter { seen.insert($0).inserted }
    }

    /// Zahl der Knoten in der höchsten Spalte (für die Höhe der Zeichenfläche).
    public static func maxColumn(_ flows: [EnergyFlowKwh], _ breakdown: [String: [EnergyDeviceKwh]]) -> Int {
        let fs = flows.filter { $0.kwh > 0 }
        let bd = usableBreakdown(breakdown)
        let targets = distinct(fs.map(\.target))
        let third = targets.reduce(0) { acc, t in
            let n = bd[t]?.filter { $0.kwh > 0 }.count ?? 0
            return acc + (n > 0 ? n : 1)
        }
        return max(distinct(fs.map(\.source)).count, targets.count, bd.isEmpty ? 0 : third)
    }

    private typealias Placed = (key: String, kwh: Double, y: Double, h: Double)

    /// Knoten und Bänder für eine Zeichenfläche der Höhe [height]. nil = keine Energieflüsse.
    /// Unbekannte Senken (neueres EMS) werden mit ihrem Schlüssel gezeichnet.
    public static func layout(
        _ flows: [EnergyFlowKwh],
        height: Double,
        pad: Double = 12,
        gap: Double = 16,
        labelH: Double = 36,
        breakdown: [String: [EnergyDeviceKwh]] = [:]
    ) -> Layout? {
        let fs = flows.filter { $0.kwh > 0 }
        let total = fs.reduce(0) { $0 + $1.kwh }
        guard total > 0 else { return nil }
        let srcs = (sources + distinct(fs.map(\.source)).filter { !sources.contains($0) })
            .filter { s in fs.contains { $0.source == s } }
        let known = consumptionTargets + ["battery", "grid"]
        let extra = distinct(fs.map(\.target)).filter { !known.contains($0) }
        let targets = (consumptionTargets + extra + ["battery", "grid"]).filter { t in fs.contains { $0.target == t } }

        let bd = usableBreakdown(breakdown)
        func targetKwh(_ t: String) -> Double { fs.filter { $0.target == t }.reduce(0) { $0 + $1.kwh } }
        struct Third { let key, parent, label: String; let kwh: Double; let pass, unassigned: Bool }
        let third: [Third] = bd.isEmpty ? [] : targets.flatMap { t -> [Third] in
            let parts = (bd[t] ?? []).filter { $0.kwh > 0 }
            if parts.isEmpty {
                return [Third(key: t, parent: t, label: targetLabels[t] ?? t, kwh: targetKwh(t), pass: true, unassigned: false)]
            }
            return parts.map {
                Third(key: "\(t):\($0.id)", parent: t, label: $0.name.nonBlank != nil ? $0.name : $0.id, kwh: $0.kwh,
                      pass: false, unassigned: $0.id == unassigned)
            }
        }
        let split = Set(third.filter { !$0.pass }.map(\.parent))

        let maxNodes = max(srcs.count, targets.count, third.count)
        let scaleTotal = max(total, third.reduce(0) { $0 + $1.kwh })
        let scale = Double(Float(max((height - 2 * pad - gap * Double(maxNodes - 1)) / scaleTotal, 0)))

        func place(_ keys: [String], _ value: (String) -> Double) -> [Placed] {
            let used = keys.reduce(0) { $0 + value($1) * scale } + gap * Double(keys.count - 1)
            var y = pad + (height - 2 * pad - used) / 2
            return keys.map { k in
                let h = max(value(k) * scale, 2)
                defer { y += h + gap }
                return (k, value(k), y, h)
            }
        }
        let left = place(srcs) { s in fs.filter { $0.source == s }.reduce(0) { $0 + $1.kwh } }
        let right = place(targets) { t in targetKwh(t) }

        var cursorL = Dictionary(uniqueKeysWithValues: left.map { ($0.key, $0.y) })
        var cursorR = Dictionary(uniqueKeysWithValues: right.map { ($0.key, $0.y) })
        var links: [Link] = []
        for s in srcs {
            for t in targets {
                guard let f = fs.first(where: { $0.source == s && $0.target == t }) else { continue }
                let h = max(f.kwh * scale, 1)
                let y0 = cursorL[s]!
                let y1 = cursorR[t]!
                cursorL[s] = y0 + h
                cursorR[t] = y1 + h
                links.append(Link(source: s, target: t, kwh: f.kwh, y0: y0, y1: y1, h: h))
            }
        }

        func nodes(_ list: [Placed], _ labels: [String: String]) -> [Node] {
            let cy = labelCenters(list.map { $0.y + $0.h / 2 }, height: height, labelH: labelH)
            return list.enumerated().map { i, p in
                Node(key: p.key, label: labels[p.key] ?? p.key, kwh: p.kwh, y: p.y, h: p.h, labelCy: cy[i])
            }
        }
        if third.isEmpty {
            return Layout(left: nodes(left, sourceLabels), right: nodes(right, targetLabels), links: links, totalKwh: total)
        }

        let placed = place(third.map(\.key)) { k in third.first { $0.key == k }!.kwh }
        let cy = labelCenters(placed.map { $0.y + $0.h / 2 }, height: height, labelH: labelH)
        let devices = third.enumerated().map { i, d in
            DeviceNode(key: d.key, parent: d.parent, label: d.label, kwh: d.kwh, y: placed[i].y, h: placed[i].h,
                       labelCy: cy[i], pass: d.pass, unassigned: d.unassigned)
        }
        var out = Dictionary(uniqueKeysWithValues: right.map { ($0.key, $0.y) })
        let deviceLinks = devices.map { d -> DeviceLink in
            let h = max(d.kwh * scale, 1)
            let y0 = out[d.parent]!
            out[d.parent] = y0 + h
            return DeviceLink(parent: d.parent, device: d.key, kwh: d.kwh, y0: y0, y1: d.y, h: h, pass: d.pass)
        }
        return Layout(left: nodes(left, sourceLabels), right: nodes(right, targetLabels), links: links, totalKwh: total,
                      devices: devices, deviceLinks: deviceLinks, split: split)
    }

    /// Beschriftungs-Mitten so verschieben, dass sich zwei Zeilen (Name + Wert) nicht überlappen.
    public static func labelCenters(_ centers: [Double], height: Double, labelH: Double) -> [Double] {
        var cy = centers.map { min(max($0, 14), height - 22) }
        guard !cy.isEmpty else { return cy }
        for i in 1..<cy.count { cy[i] = max(cy[i], cy[i - 1] + labelH) }
        cy[cy.count - 1] = min(cy[cy.count - 1], height - 22)
        if cy.count >= 2 {
            for i in stride(from: cy.count - 2, through: 0, by: -1) { cy[i] = min(cy[i], cy[i + 1] - labelH) }
        }
        return cy
    }

    /// Verbrauch nach Herkunft (kWh je Quelle), für die Zeile unter dem Diagramm.
    public static func consumptionBySource(_ flows: [EnergyFlowKwh]) -> [String: Double] {
        Dictionary(uniqueKeysWithValues: sources.map { s in
            (s, flows.filter { $0.source == s && consumptionTargets.contains($0.target) }.reduce(0) { $0 + $1.kwh })
        })
    }

    // MARK: Zeitraum

    public static func shift(_ date: LocalDate, _ period: EnergyPeriod, _ delta: Int) -> LocalDate {
        switch period {
        case .day: return date.plusDays(delta)
        case .month: return date.plusMonths(delta)
        case .year: return date.plusYears(delta)
        }
    }

    /// Liegt der Zeitraum von [date] in der Zukunft relativ zu [today]? (Weiter-Knopf sperren)
    public static func isFuture(_ date: LocalDate, _ period: EnergyPeriod, today: LocalDate) -> Bool {
        switch period {
        case .day: return date > today
        case .month: return date.year > today.year || (date.year == today.year && date.month > today.month)
        case .year: return date.year > today.year
        }
    }

    public static func title(_ date: LocalDate, _ period: EnergyPeriod, today: LocalDate) -> String {
        switch period {
        case .day:
            if date == today { return "Heute" }
            if date == today.minusDays(1) { return "Gestern" }
            return "\(EMSTime.weekdayShort[date.weekdayIndex]), \(date.day). \(EMSTime.monthShort[date.month - 1]) \(date.year)"
        case .month:
            return "\(EMSTime.monthFull[date.month - 1]) \(date.year)"
        case .year:
            return String(date.year)
        }
    }

    public struct Coverage: Equatable, Sendable {
        public let recorded: Int
        public let expected: Int
        public let percent: Int
        public var missingHours: Double { Double(expected - recorded) / 4.0 }
    }

    /// Wie vollständig der Zeitraum aufgezeichnet ist: gespeicherte 15-min-Werte gegen die bis jetzt
    /// möglichen. nil = vollständig oder nicht bestimmbar.
    public static func coverage(_ startIso: String?, _ endIso: String?, _ bucketCount: Int?, now: Date) -> Coverage? {
        guard let bucketCount, let start = EMSTime.parse(startIso), let end = EMSTime.parse(endIso),
              startIso?.contains("T") == true else { return nil }
        let until = now < end ? now : end
        guard until > start else { return nil }
        // laufende Viertelstunde zählt mit (der Recorder liefert den offenen Bucket)
        let minutes = Int(until.timeIntervalSince(start) / 60)
        let expected = (minutes + 14) / 15
        if expected <= 0 || bucketCount >= expected { return nil }
        let pct = min(max(Fmt.roundInt(Double(bucketCount) * 100 / Double(expected)), 0), 99)
        return Coverage(recorded: bucketCount, expected: expected, percent: pct)
    }
}
