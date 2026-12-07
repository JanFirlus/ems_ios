import Foundation

/// Texte für Abfahrten (gleiche Logik wie charge-state.js departureState im Web).
public enum Departures {
    public static let zone = EMSTime.berlin
    private static let weekdayShort = ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"]

    public enum Kind: Sendable { case hold, charge, cheap, done }

    public struct State: Equatable, Sendable {
        public let kind: Kind
        public let label: String
        public let details: [String]
    }

    public static func parse(_ iso: String?) -> Date? { EMSTime.parse(iso) }

    /// "Mo., 07.12. 07:00" bzw. "07:00" in Ortszeit.
    public static func fmt(_ iso: String?, withDay: Bool = true) -> String {
        guard let t = parse(iso) else { return "–" }
        return withDay ? "\(EMSTime.weekdayDay(t, zone: zone)) \(EMSTime.clock(t, zone: zone))" : EMSTime.clock(t, zone: zone)
    }

    /// [0,1,2,3,4] -> "Mo–Fr", [5,6] -> "Sa, So", alle -> "täglich".
    public static func weekdaysLabel(_ days: [Int]) -> String {
        let list = Array(Set(days.filter { (0...6).contains($0) })).sorted()
        if list.count == 7 { return "täglich" }
        if list.isEmpty { return "–" }
        var runs: [(Int, Int)] = []
        for d in list {
            if let last = runs.last, d == last.1 + 1 {
                runs[runs.count - 1].1 = d
            } else {
                runs.append((d, d))
            }
        }
        return runs.map { a, b in
            if b - a >= 2 { return "\(weekdayShort[a])–\(weekdayShort[b])" }
            if a == b { return weekdayShort[a] }
            return "\(weekdayShort[a]), \(weekdayShort[b])"
        }.joined(separator: ", ")
    }

    public static func itemText(_ d: Departure) -> String {
        let whenText = d.kind == "once" ? fmt(d.at) : "\(weekdaysLabel(d.weekdays)) \(d.time ?? "–")"
        return "\(whenText) · \(Fmt.roundInt(d.targetSoc)) %" + (d.label.map { " · \($0)" } ?? "")
    }

    private static func num(_ v: Double) -> String { Fmt.fixed(v, 1).removingSuffix(",0") }

    public static func state(_ plan: DeparturePlan) -> State {
        let target = "\(Fmt.roundInt(plan.targetSoc)) % bis \(fmt(plan.departureAt))"
        let kind: Kind
        let label: String
        if plan.phase == "done" {
            (kind, label) = (.done, "Ziel erreicht (\(target))")
        } else if plan.phase == "charge" && plan.via == "octopus" {
            (kind, label) = (.charge, "Octopus lädt: \(target)")
        } else if plan.phase == "charge" {
            (kind, label) = (.charge, "Lädt bis zur Abfahrt: \(target)")
        } else if plan.gridNow {
            (kind, label) = (.cheap, "Günstiger Slot: \(target)")
        } else {
            (kind, label) = (.hold, "Wartet: \(target)")
        }
        var details: [String] = []
        if plan.phase == "hold" {
            details.append("\(plan.via == "octopus" ? "Octopus aktiv" : "spätestens Start") ab \(fmt(plan.latestStart))")
            if plan.pvCapReached {
                details.append("Akkuschonung: PV-Überschuss nur bis \(Fmt.roundInt(plan.pvUntilSoc)) %")
            } else if plan.pvUntilSoc < plan.targetSoc {
                details.append("bis dahin PV-Überschuss bis \(Fmt.roundInt(plan.pvUntilSoc)) %")
            } else {
                details.append("bis dahin PV-Überschuss")
            }
            if plan.via == "tariff" && !plan.windows.isEmpty {
                details.append("günstige Zeiten: " + plan.windows.prefix(3).map { "\(fmt($0.start))–\(fmt($0.end, withDay: false))" }
                    .joined(separator: ", "))
            }
        }
        if plan.early {
            details.append(plan.pvExpectedKwh.map { "kein Warten: bis zum Spätstart nur \(num($0)) kWh PV erwartet" }
                ?? "kein Warten: keine PV-Prognose")
            if plan.pvUntilSoc < plan.targetSoc {
                details.append("vorerst bis \(Fmt.roundInt(plan.pvUntilSoc)) %, Rest ab \(fmt(plan.latestStart))")
            }
        }
        if plan.phase == "charge", let t = plan.octopusTarget {
            details.append("Octopus-Ziel \(Fmt.roundInt(t.soc)) % bis \(t.time)")
        }
        let via = ["octopus": "Octopus", "tariff": "günstige Strompreise", "ems": "EMS sofort"][plan.via] ?? plan.via
        let soc = plan.soc.map { "SoC \(Fmt.roundInt($0)) %" } ?? "SoC unbekannt"
        details.append("\(soc) · Bedarf \(num(plan.needKwh)) kWh · \(num(plan.powerKw)) kW · über \(via)")
        return State(kind: kind, label: label, details: details)
    }

    /// Octopus-Abfahrtsziel aus OctopusDevice.targetOverride ([SoC, "HH:MM"]), sonst nil.
    public static func overrideText(_ raw: [JSONValue]?) -> String? {
        guard let raw, raw.count >= 2, let soc = raw[0].doubleValue, let time = raw[1].stringValue else { return nil }
        return "Abfahrtsziel aktiv: \(Fmt.roundInt(soc)) % bis \(time)"
    }

    /// "HH:MM" gültig?
    public static func parseTime(_ text: String) -> LocalTime? {
        let parts = text.trimmed.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2, let h = Int(parts[0]), let m = Int(parts[1]) else { return nil }
        return LocalTime(h, m)
    }

    /// Einmalige Abfahrt: Datum + Uhrzeit (Ortszeit) als ISO ohne Zone – der Server liest das als Ortszeit.
    public static func localIso(_ date: LocalDate, _ time: LocalTime) -> String { "\(date)T\(time)" }

    /// Nächste [count] Tage ab heute (Ortszeit) für die Datumsauswahl.
    public static func nextDays(_ today: LocalDate, count: Int = 21) -> [LocalDate] {
        (0..<count).map { today.plusDays($0) }
    }

    public static func dayLabel(_ date: LocalDate) -> String {
        "\(EMSTime.weekdayShort[date.weekdayIndex]), \(Fmt.pad2(date.day)).\(Fmt.pad2(date.month)).\(date.year)"
    }

    /// Uhrzeiten im Raster [stepMin] von [from] bis [to] ("HH:MM" oder "HH:MM:SS"), wie timeSlots() in der Android-App.
    public static func timeSlots(_ from: String, _ to: String, stepMin: Int) -> [String] {
        func toMin(_ t: String) -> Int? {
            let p = t.split(separator: ":", omittingEmptySubsequences: false)
            guard let h = p.first.flatMap({ Int($0) }) else { return nil }
            return h * 60 + (p.count > 1 ? Int(p[1]) ?? 0 : 0)
        }
        let start = toMin(from) ?? 4 * 60
        let end = toMin(to) ?? 17 * 60
        guard start <= end else { return [] }
        return stride(from: start, through: end, by: max(stepMin, 1)).map { Fmt.pad2($0 / 60) + ":" + Fmt.pad2($0 % 60) }
    }
}
