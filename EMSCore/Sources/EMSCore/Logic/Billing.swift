import Foundation

/// Interne Ladeabrechnung (ems-stack app/core/billing.py): Abfrage bauen und Werte deutsch formatieren.
public enum Billing {
    public static let groups = [
        ("vehicle", "Fahrzeug"),
        ("driver", "Fahrer"),
        ("cost_center", "Kostenstelle"),
        ("wallbox", "Ladepunkt"),
    ]

    private static func parseYearMonth(_ ym: String) -> (Int, Int)? {
        let parts = ym.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 2, parts[0].count == 4, parts[1].count == 2,
              parts[0].allSatisfy(\.isNumber), parts[1].allSatisfy(\.isNumber),
              let y = Int(parts[0]), let m = Int(parts[1]), (1...12).contains(m) else { return nil }
        return (y, m)
    }

    /// "2026-12" -> "Dezember 2026", unbekanntes Format bleibt stehen.
    public static func monthLabel(_ ym: String) -> String {
        guard let (y, m) = parseYearMonth(ym) else { return ym }
        return "\(EMSTime.monthFull[m - 1]) \(y)"
    }

    public static func currentMonth(_ today: LocalDate = LocalDate.today()) -> String {
        String(format: "%04d-%02d", today.year, today.month)
    }

    /// Query-String für /report, /report.csv, /report.pdf (rateCt nil = ohne Abrechnungspreis).
    public static func query(_ month: String, _ groupBy: String, _ rateCt: Double?) -> String {
        var parts = ["month=" + enc(month), "group_by=" + enc(groupBy)]
        if let rateCt { parts.append("rate_ct=" + Fmt.fixed(rateCt, 2, comma: false)) }
        return parts.joined(separator: "&")
    }

    /// Eingabe "30", "30,5" oder "" -> 30.0, 30.5, nil; ungültig -> nil.
    public static func parseRate(_ input: String) -> Double? {
        let s = input.trimmed.replacingOccurrences(of: ",", with: ".")
        guard !s.isEmpty, let v = Double(s), (0.0...500.0).contains(v) else { return nil }
        return v
    }

    public static func kwh(_ v: Double?) -> String { v.map { Fmt.fixed($0, 1) + " kWh" } ?? "–" }

    public static func eur(_ v: Double?, estimated: Bool = false) -> String {
        guard let v else { return "–" }
        return (estimated ? "≈ " : "") + Fmt.fixed(v, 2) + " €"
    }

    public static func ct(_ v: Double?) -> String { v.map { Fmt.fixed($0, 1) + " ct/kWh" } ?? "–" }

    public static func percent(_ share: Double?) -> String {
        share.map { "\(Fmt.roundInt($0 * 100)) %" } ?? "–"
    }

    /// Dateiname aus dem Zeitraum, z. B. ladeabrechnung-2026-12.pdf
    public static func fileName(_ month: String, _ ext: String) -> String {
        "ladeabrechnung-" + month.filter { $0.isLetter || $0.isNumber || $0 == "-" } + "." + ext
    }

    /// Wie URLEncoder.encode(s, "UTF-8") mit %20 statt +.
    static func enc(_ s: String) -> String {
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_.*")
        return s.addingPercentEncoding(withAllowedCharacters: allowed) ?? s
    }
}
