import Foundation

/// Zählerstand vom 31.12., 24:00 Uhr (wie yearEndRows in app.js im Web). Gerechnet wird im EMS.
public enum YearEnd {
    public struct Row: Equatable, Sendable {
        public let label: String
        public let value: String
        /// Zähler und wie der Stand zustande kam
        public let detail: String
    }

    public struct Card: Equatable, Sendable {
        /// "Stand am 31.12.2026, 24:00 Uhr"
        public let title: String
        public let rows: [Row]
        public let note: String?
    }

    /// nil = nichts bekannt oder EMS ohne diese Angabe.
    public static func card(_ data: YearEndReadings?, startReadingAuto: Bool) -> Card? {
        guard let data, !data.readings.isEmpty else { return nil }
        let day = EnergyReports.date(data.date).map(full) ?? data.date
        return Card(title: "Stand am \(day), 24:00 Uhr", rows: data.readings.map(row),
                    note: startReadingAuto
                        ? "Das EMS hat den Stand für Bezug selbst als Zählerstand zu Beginn der Jahresabrechnung übernommen." : nil)
    }

    private static func row(_ r: YearEndReading) -> Row {
        guard let value = r.valueKwh else {
            return Row(label: r.label, value: "nicht ermittelbar", detail: "Messwerte seit dem Jahreswechsel fehlen")
        }
        let at = EMSTime.parse(r.readAt).map { full(EMSTime.localDate($0)) } ?? "–"
        let how = !r.calculated ? "Ablesung vom \(at)"
            : r.approx ? "ungefähr, berechnet aus dem Stand vom \(at)" : "berechnet aus dem Stand vom \(at)"
        return Row(label: r.label, value: kwh(value), detail: [r.source?.nonBlank, how].compactMap { $0 }.joined(separator: " · "))
    }

    private static func full(_ d: LocalDate) -> String { "\(Fmt.pad2(d.day)).\(Fmt.pad2(d.month)).\(d.year)" }

    /// "12.345,6 kWh": Zählerstände sind lang, deshalb anders als sonst mit Tausenderpunkt.
    private static func kwh(_ value: Double) -> String {
        let parts = Fmt.fixed(value, 1).split(separator: ",")
        var whole = ""
        for (i, ch) in parts[0].reversed().enumerated() {
            if i > 0, i % 3 == 0, ch != "-" { whole.append(".") }
            whole.append(ch)
        }
        return String(whole.reversed()) + (parts[1] == "0" ? "" : "," + parts[1]) + " kWh"
    }
}

public extension EmsApi {
    /// nil = nichts bekannt oder EMS ohne diese Angabe (bis v0.28.0).
    func loadYearEnd() async throws -> YearEnd.Card? {
        let overview: SupplierOverview
        do {
            overview = try await get("/api/v1/supplier/overview")
        } catch let e as ApiException where e.code == 404 {
            return nil
        }
        guard let data = overview.yearEndReadings else { return nil }
        var auto = false
        if overview.annualBillEnabled {
            // Nur für den Hinweis: Scheitert der Abruf, bleiben die Zählerstände trotzdem sichtbar
            auto = (try? await get("/api/v1/supplier/annual-bill", as: AnnualBill.self))?.consumption.startReadingAuto ?? false
            try Task.checkCancellation()
        }
        return YearEnd.card(data, startReadingAuto: auto)
    }
}
