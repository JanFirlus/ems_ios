import Foundation

/// Energieberichte für Tag, Woche, Monat und Jahr (Port von energy-reports.js im Web). Zahlen und Sätze
/// rechnet das EMS, hier steht nur die Darstellung.
public enum EnergyReports {
    public static let periods = ["day", "week", "month", "year"]
    public static let periodLabels = ["day": "Tag", "week": "Woche", "month": "Monat", "year": "Jahr"]
    public static let choiceLabels = ["day": "Täglich", "week": "Wöchentlich", "month": "Monatlich", "year": "Jährlich"]

    public enum Tone: Sendable { case good, bad, neutral }

    public struct Tile: Equatable, Sendable {
        public let label: String
        public let value: String
        public let sub: String?
    }

    public struct Row: Equatable, Sendable {
        public let label: String
        public let now: String
        public let reference: String
        /// "+18 %"
        public let change: String
        /// "+225,8 kWh", nil wenn [change] das schon sagt
        public let amount: String?
        public let tone: Tone
        /// Abweichender Umfang dieser Zeile
        public let scope: String?
    }

    public struct Comparison: Equatable, Sendable {
        public let label: String
        public let title: String
        public let findings: [String]
        public let rows: [Row]
        public let note: String?
    }

    // MARK: Zeiträume

    public static func date(_ iso: String) -> LocalDate? {
        EMSTime.parse(iso + "T12:00:00Z").map { EMSTime.localDate($0, zone: TimeZone(identifier: "UTC")!) }
    }

    /// "Do., 31.12.2026", "21.12.2026 – 27.12.2026", "Dezember 2026", "2026"
    public static func title(_ period: String, _ start: String) -> String {
        guard let d = date(start) else { return start }
        switch period {
        case "day": return "\(EMSTime.weekdayShort[d.weekdayIndex]), \(full(d))"
        case "week": return "\(full(d)) – \(full(d.plusDays(6)))"
        case "month": return "\(EMSTime.monthFull[d.month - 1]) \(d.year)"
        default: return String(d.year)
        }
    }

    private static func full(_ d: LocalDate) -> String { "\(Fmt.pad2(d.day)).\(Fmt.pad2(d.month)).\(d.year)" }

    /// Erster Tag des Zeitraums davor (-1) oder danach (+1)
    public static func step(_ period: String, _ start: String, _ by: Int) -> String {
        guard let d = date(start) else { return start }
        switch period {
        case "day": return d.plusDays(by).description
        case "week": return d.plusDays(7 * by).description
        case "month": return LocalDate(d.year, d.month, 1).plusMonths(by).description
        default: return LocalDate(d.year + by, 1, 1).description
        }
    }

    /// ISO-Daten sortieren wie Text
    public static func canGoBack(_ o: ReportsOverview, _ start: String) -> Bool { o.firstDay.map { start > $0 } ?? false }
    public static func canGoForward(_ o: ReportsOverview, _ period: String, _ start: String) -> Bool {
        o.latest[period].map { start < $0 } ?? false
    }

    /// Neue Berichte für den Hinweis in der Übersicht: je Art nur der letzte abgeschlossene Zeitraum.
    public static func fresh(_ o: ReportsOverview) -> [ReportRef] {
        periods.compactMap { p in o.unread.first { $0.period == p && $0.start == o.latest[p] } }
    }

    /// "täglich, monatlich"
    public static func choiceText(_ s: ReportSettings) -> String {
        let names = periods.filter(s.periods.contains).compactMap { choiceLabels[$0]?.lowercased() }
        return names.isEmpty ? "Keine Berichte gewählt" : names.joined(separator: ", ")
    }

    /// Auswahl ändern, ohne die im Web gewählte Art der Auswertung anzufassen.
    public static func body(_ s: ReportSettings, _ period: String, on: Bool) -> JSONObject {
        let chosen = periods.filter { $0 == period ? on : s.periods.contains($0) }
        return ["periods": .array(chosen.map { .string($0) }), "method": .string(s.method),
                "provider": s.provider.map { .string($0) } ?? .null]
    }

    // MARK: Darstellung

    public static func format(_ value: Double?, _ unit: String) -> String {
        guard let value else { return "–" }
        switch unit {
        case "pct": return Fmt.fixed(value, 0) + " %"
        case "eur": return Fmt.fixed(value, 2) + " €"
        default: return Fmt.fixed(value, abs(value) >= 100 ? 0 : 1) + " kWh"
        }
    }

    private static func measured(_ have: Int, _ r: EnergyReport) -> String {
        "\(have) von \(r.unitsExpected) " + (r.unit == "quarter" ? "Viertelstunden" : "Tagen")
    }

    public static func gaps(_ r: EnergyReport) -> String? {
        guard r.hasData, r.unitsMeasured < r.unitsExpected else { return nil }
        return "Nicht vollständig gemessen: \(measured(r.unitsMeasured, r)). Werte sind Teilsummen."
    }

    public static func tiles(_ r: EnergyReport) -> [Tile] {
        r.values.filter { $0.value != nil }.map { v in
            Tile(label: v.label, value: format(v.value, v.unit),
                 sub: v.complete ? nil : "Teilsumme, gemessen: \(measured(v.units, r))")
        }
    }

    public static func comparison(_ r: EnergyReport, _ c: ReportComparison) -> Comparison {
        func result(_ rows: [Row], _ note: String?) -> Comparison {
            Comparison(label: c.label, title: title(r.period, c.start), findings: c.findings, rows: rows, note: note)
        }
        guard c.available, let base = c.metrics.first else {
            return result([], "Für diesen Zeitraum gibt es keine vergleichbaren Messwerte.")
        }
        func counted(_ m: ReportMetric) -> String {
            "\(m.units) gemeinsame " + (r.unit == "quarter" ? "Viertelstunden" : "Tage")
        }
        var note: String?
        if base.basis == "common" {
            note = "Lücken in den Messwerten, verglichen sind nur \(counted(base))."
        } else if c.unitsExpected != r.unitsExpected, r.unit == "day" {
            note = "Unterschiedlich lang: \(r.unitsExpected) gegenüber \(c.unitsExpected) Tagen."
        }
        let rows = c.metrics.compactMap { m -> Row? in
            guard let v = r.values.first(where: { $0.key == m.key }) else { return nil }
            let own = m.basis != base.basis || m.units != base.units
            return row(v, m, scope: own && m.basis == "common" ? counted(m) : nil)
        }
        return result(rows, note)
    }

    private static func row(_ v: ReportValue, _ m: ReportMetric, scope: String?) -> Row {
        // Gerundet 0 ist ±0
        func sign(_ text: String) -> String {
            let zero = text.rangeOfCharacter(from: CharacterSet(charactersIn: "123456789")) == nil
            return (zero ? "±" : m.diff > 0 ? "+" : "−") + text
        }
        let amount = sign(v.unit == "pct" ? "\(Fmt.fixed(abs(m.diff), 0)) Punkte" : format(abs(m.diff), v.unit))
        let pct = m.diffPct.map { sign("\(Fmt.fixed(abs($0), 0)) %") }
        let notable = m.diffPct.map { abs($0) >= 3 } ?? (abs(m.diff) >= 1)
        let tone: Tone = v.better == nil || !notable ? .neutral : (m.diff > 0) == (v.better == "up") ? .good : .bad
        return Row(label: v.label, now: format(m.value, v.unit), reference: format(m.reference, v.unit),
                   change: pct ?? amount, amount: pct == nil ? nil : amount, tone: tone, scope: scope)
    }
}

public extension EmsApi {
    /// nil = EMS ohne Energieberichte (vor v0.28.0).
    func loadReports() async throws -> ReportsOverview? {
        do {
            return try await get("/api/v1/reports", as: ReportsOverview.self)
        } catch let e as ApiException where e.code == 404 {
            return nil
        }
    }

    func loadReport(_ period: String, _ start: String) async throws -> EnergyReport {
        try await get("/api/v1/reports/\(EmsApi.pathEnc(period))?date=\(EmsApi.pathEnc(start))")
    }

    func markReportRead(_ period: String, _ start: String) async throws {
        try await sendRaw("POST", "/api/v1/reports/\(EmsApi.pathEnc(period))/read?date=\(EmsApi.pathEnc(start))")
    }

    func saveReportSettings(_ body: JSONObject) async throws -> ReportsOverview {
        try await send("PUT", "/api/v1/reports/settings", body: body)
    }
}
