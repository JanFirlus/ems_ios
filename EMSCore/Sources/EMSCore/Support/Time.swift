import Foundation

/// Kalenderdatum ohne Zeitzone (java.time.LocalDate).
public struct LocalDate: Hashable, Comparable, Sendable, CustomStringConvertible {
    public let year: Int
    public let month: Int
    public let day: Int

    public init(_ year: Int, _ month: Int, _ day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    static var utcCalendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }

    var noonUTC: Date {
        LocalDate.utcCalendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    init(noonUTC date: Date) {
        let c = LocalDate.utcCalendar.dateComponents([.year, .month, .day], from: date)
        self.init(c.year!, c.month!, c.day!)
    }

    public func plusDays(_ n: Int) -> LocalDate {
        LocalDate(noonUTC: LocalDate.utcCalendar.date(byAdding: .day, value: n, to: noonUTC)!)
    }

    public func minusDays(_ n: Int) -> LocalDate { plusDays(-n) }

    /// Wie Java plusMonths: Tag wird aufs Monatsende gekürzt.
    public func plusMonths(_ n: Int) -> LocalDate {
        LocalDate(noonUTC: LocalDate.utcCalendar.date(byAdding: .month, value: n, to: noonUTC)!)
    }

    public func plusYears(_ n: Int) -> LocalDate {
        LocalDate(noonUTC: LocalDate.utcCalendar.date(byAdding: .year, value: n, to: noonUTC)!)
    }

    /// 0 = Montag … 6 = Sonntag (wie das EMS)
    public var weekdayIndex: Int {
        let w = LocalDate.utcCalendar.component(.weekday, from: noonUTC) // 1 = Sonntag
        return (w + 5) % 7
    }

    public static func < (a: LocalDate, b: LocalDate) -> Bool {
        (a.year, a.month, a.day) < (b.year, b.month, b.day)
    }

    /// ISO "2026-12-07"
    public var description: String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }

    /// Heutiges Datum in [zone].
    public static func today(in zone: TimeZone = EMSTime.berlin, now: Date = Date()) -> LocalDate {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = zone
        let d = c.dateComponents([.year, .month, .day], from: now)
        return LocalDate(d.year!, d.month!, d.day!)
    }
}

/// Uhrzeit ohne Datum (java.time.LocalTime, Minutengenau).
public struct LocalTime: Hashable, Sendable, CustomStringConvertible {
    public let hour: Int
    public let minute: Int

    public init?(_ hour: Int, _ minute: Int) {
        guard (0...23).contains(hour), (0...59).contains(minute) else { return nil }
        self.hour = hour
        self.minute = minute
    }

    public var description: String { Fmt.pad2(hour) + ":" + Fmt.pad2(minute) }
}

/// Zeitpunkte und deutsche Datumsformate (ersetzt java.time in der Android-App).
public enum EMSTime {
    public static let berlin = TimeZone(identifier: "Europe/Berlin")!

    /// Wie Java (CLDR, Locale.GERMANY) für "EE"/"EEE": "Mo.", "Di." …; Index 0 = Montag.
    public static let weekdayShort = ["Mo.", "Di.", "Mi.", "Do.", "Fr.", "Sa.", "So."]
    public static let monthShort = ["Jan.", "Feb.", "März", "Apr.", "Mai", "Juni", "Juli", "Aug.", "Sept.", "Okt.", "Nov.", "Dez."]
    public static let monthFull = ["Januar", "Februar", "März", "April", "Mai", "Juni", "Juli", "August",
                                   "September", "Oktober", "November", "Dezember"]

    private static let isoPattern = try! NSRegularExpression(
        pattern: #"^(\d{4})-(\d{2})-(\d{2})[T ](\d{2}):(\d{2})(?::(\d{2})(?:[.,](\d+))?)?(Z|z|[+-]\d{2}(?::?\d{2})?)?$"#)

    /// ISO-8601 mit Offset (OffsetDateTime) oder ohne (LocalDateTime, gilt dann als UTC wie in der Android-App).
    public static func parse(_ iso: String?) -> Date? {
        guard let iso = iso?.trimmed, !iso.isEmpty else { return nil }
        let ns = iso as NSString
        guard let m = isoPattern.firstMatch(in: iso, range: NSRange(location: 0, length: ns.length)) else { return nil }
        func group(_ i: Int) -> String? {
            let r = m.range(at: i)
            return r.location == NSNotFound ? nil : ns.substring(with: r)
        }
        var offset = 0
        if let z = group(8), z != "Z", z != "z" {
            let sign = z.hasPrefix("-") ? -1 : 1
            let digits = z.dropFirst().replacingOccurrences(of: ":", with: "")
            let h = Int(digits.prefix(2)) ?? 0
            let mi = digits.count >= 4 ? Int(digits.suffix(2)) ?? 0 : 0
            offset = sign * (h * 3600 + mi * 60)
        }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: offset)!
        var comps = DateComponents(
            year: Int(group(1)!), month: Int(group(2)!), day: Int(group(3)!),
            hour: Int(group(4)!), minute: Int(group(5)!), second: Int(group(6) ?? "0"))
        guard let month = comps.month, (1...12).contains(month), let day = comps.day, (1...31).contains(day),
              let hour = comps.hour, hour <= 23, let minute = comps.minute, minute <= 59 else { return nil }
        comps.nanosecond = 0
        guard let base = cal.date(from: comps) else { return nil }
        // Kalender rechnet ungültige Tage (31.02.) still um, Java lehnt sie ab
        let check = cal.dateComponents([.month, .day], from: base)
        guard check.month == month, check.day == day else { return nil }
        if let frac = group(7) {
            let f = Double("0." + frac) ?? 0
            return base.addingTimeInterval(f)
        }
        return base
    }

    public struct Parts {
        public let year, month, day, hour, minute, second, weekday: Int // weekday 0 = Montag
    }

    public static func parts(_ date: Date, zone: TimeZone = berlin) -> Parts {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = zone
        let c = cal.dateComponents([.year, .month, .day, .hour, .minute, .second, .weekday], from: date)
        return Parts(year: c.year!, month: c.month!, day: c.day!, hour: c.hour!, minute: c.minute!,
                     second: c.second!, weekday: (c.weekday! + 5) % 7)
    }

    public static func localDate(_ date: Date, zone: TimeZone = berlin) -> LocalDate {
        let p = parts(date, zone: zone)
        return LocalDate(p.year, p.month, p.day)
    }

    /// "HH:mm"
    public static func clock(_ date: Date, zone: TimeZone = berlin, seconds: Bool = false) -> String {
        let p = parts(date, zone: zone)
        return Fmt.pad2(p.hour) + ":" + Fmt.pad2(p.minute) + (seconds ? ":" + Fmt.pad2(p.second) : "")
    }

    /// "dd.MM. HH:mm"
    public static func dayClock(_ date: Date, zone: TimeZone = berlin) -> String {
        let p = parts(date, zone: zone)
        return "\(Fmt.pad2(p.day)).\(Fmt.pad2(p.month)). \(Fmt.pad2(p.hour)):\(Fmt.pad2(p.minute))"
    }

    /// "Mo., 07.12."
    public static func weekdayDay(_ date: Date, zone: TimeZone = berlin) -> String {
        let p = parts(date, zone: zone)
        return "\(weekdayShort[p.weekday]), \(Fmt.pad2(p.day)).\(Fmt.pad2(p.month))."
    }

    /// Instant -> ISO mit "Z", wie Instant.toString() (für Tests und Requests).
    public static func isoUTC(_ date: Date) -> String {
        let p = parts(date, zone: TimeZone(identifier: "UTC")!)
        return String(format: "%04d-%02d-%02dT%02d:%02d:%02dZ", p.year, p.month, p.day, p.hour, p.minute, p.second)
    }
}
