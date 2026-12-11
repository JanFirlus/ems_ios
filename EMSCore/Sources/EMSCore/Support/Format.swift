import Foundation

/// Zahlen wie Javas String.format(Locale.GERMANY, "%.Nf", x): Dezimalkomma, kein Tausenderpunkt,
/// kaufmännisch gerundet (HALF_UP auf der kürzesten Dezimaldarstellung), damit App und
/// Android-App dieselben Texte zeigen.
public enum Fmt {
    public static func fixed(_ value: Double, _ digits: Int, comma: Bool = true) -> String {
        guard value.isFinite else { return String(value) }
        var src = Decimal(string: String(value)) ?? Decimal(value)
        var rounded = Decimal()
        NSDecimalRound(&rounded, &src, digits, .plain)
        let negative = rounded < 0
        var text = (negative ? -rounded : rounded).description
        // description kann Exponenten nicht enthalten, aber ggf. weniger Nachkommastellen
        var parts = text.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        if parts.count == 1 { parts.append("") }
        if digits > 0 {
            let frac = parts[1].padding(toLength: digits, withPad: "0", startingAt: 0)
            text = parts[0] + (comma ? "," : ".") + frac
        } else {
            text = parts[0]
        }
        let isZero = rounded == 0
        return (negative && !isZero ? "-" : "") + text
    }

    /// Wie Kotlins roundToInt()/Math.round: x.5 rundet Richtung +∞.
    public static func roundInt(_ value: Double) -> Int {
        guard value.isFinite else { return 0 }
        return Int((value + 0.5).rounded(.down))
    }

    /// Ganze Zahl ohne Nachkommastellen, sonst kürzeste Darstellung (wie fmtNum in DeviceGroups.kt).
    public static func plain(_ v: Double) -> String {
        if v.truncatingRemainder(dividingBy: 1) == 0, abs(v) < 1e15 { return String(Int64(v)) }
        return String(v)
    }

    public static func pad2(_ n: Int) -> String { n < 10 ? "0\(n)" : "\(n)" }
}

public extension String {
    /// Kotlin removeSuffix
    func removingSuffix(_ suffix: String) -> String {
        hasSuffix(suffix) ? String(dropLast(suffix.count)) : self
    }

    func removingPrefix(_ prefix: String) -> String {
        hasPrefix(prefix) ? String(dropFirst(prefix.count)) : self
    }

    /// Kotlin trimEnd(char)
    func trimmingTrailing(_ ch: Character) -> String {
        var s = Substring(self)
        while s.last == ch { s = s.dropLast() }
        return String(s)
    }

    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }

    /// nil statt Leerstring (Kotlin takeIf { it.isNotBlank() })
    var nonBlank: String? { trimmed.isEmpty ? nil : self }
}
