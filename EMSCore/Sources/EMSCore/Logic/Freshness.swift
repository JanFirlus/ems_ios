import Foundation

/// Zustand eines angezeigten Datenbereichs. Ein erfolgreicher HTTP-Abruf kann trotzdem
/// veraltete Messwerte enthalten (Gerät antwortet nicht, Backend liefert den letzten guten
/// Wert mit age_s/stale) – deshalb getrennt von connectionLost.
public enum DataPhase: Sendable {
    /// Noch nie geladen, Abruf läuft.
    case loading
    /// Noch nie geladen, Abruf fehlgeschlagen.
    case failed
    /// Letzte Werte da, aber der letzte Abruf ist fehlgeschlagen.
    case connectionLost
    /// Abruf ok, aber Messwerte älter als die Schwelle bzw. vom Backend als veraltet markiert.
    case stale
    /// Abruf ok, Werte aktuell (oder Alter nicht bekannt).
    case fresh
}

public struct Freshness: Equatable, Sendable {
    public let phase: DataPhase
    /// Zeitpunkt der Messwerte, wenn das Backend das Alter liefert.
    public let measuredAt: Date?
    /// Zeitpunkt des letzten erfolgreichen Abrufs.
    public let receivedAt: Date?
    public let staleSources: [String]

    public init(phase: DataPhase, measuredAt: Date?, receivedAt: Date?, staleSources: [String] = []) {
        self.phase = phase
        self.measuredAt = measuredAt
        self.receivedAt = receivedAt
        self.staleSources = staleSources
    }

    /// - Parameters:
    ///   - receivedAt: Zeitpunkt der Antwort, aus der die Daten stammen (Client-Uhr)
    ///   - ageS: Alter der Messwerte laut Backend (relativ zur Antwort), nil = liefert der Endpunkt nicht
    public static func of(
        hasData: Bool,
        error: String?,
        receivedAt: Date?,
        ageS: Double? = nil,
        backendStale: Bool = false,
        staleSources: [String] = [],
        now: Date = Date(),
        staleAfterS: Double = ChargeStates.staleAfterS
    ) -> Freshness {
        let measuredAt: Date? = {
            guard let r = receivedAt, let a = ageS else { return nil }
            return r.addingTimeInterval(-(Double(Int64(a * 1000)) / 1000))
        }()
        let phase: DataPhase
        if !hasData && error != nil {
            phase = .failed
        } else if !hasData {
            phase = .loading
        } else if error != nil {
            phase = .connectionLost
        } else if backendStale || !staleSources.isEmpty {
            phase = .stale
        } else if let m = measuredAt, now.timeIntervalSince(m) > staleAfterS {
            phase = .stale
        } else {
            phase = .fresh
        }
        return Freshness(phase: phase, measuredAt: measuredAt, receivedAt: receivedAt, staleSources: staleSources)
    }

    /// Aktuelles Alter der Messwerte in s (läuft weiter, auch ohne neuen Abruf).
    public func ageNowS(now: Date = Date()) -> Double? {
        measuredAt.map { now.timeIntervalSince($0) }
    }

    private static func clock(_ at: Date, zone: TimeZone, now: Date, seconds: Bool = false) -> String {
        if EMSTime.localDate(at, zone: zone) != EMSTime.localDate(now, zone: zone) {
            return EMSTime.dayClock(at, zone: zone)
        }
        return EMSTime.clock(at, zone: zone, seconds: seconds)
    }

    /// Text für den Hinweis am Bereich, nil = nichts anzeigen.
    /// Mit Backend-Alter heißt es "Messwerte von …", sonst nur "Zuletzt abgerufen …".
    public func label(zone: TimeZone = EMSTime.berlin, now: Date = Date(), showFresh: Bool = false) -> String? {
        var stand: String?
        if let m = measuredAt {
            stand = "Messwerte von \(Freshness.clock(m, zone: zone, now: now))"
        } else if let r = receivedAt {
            stand = "Zuletzt abgerufen \(Freshness.clock(r, zone: zone, now: now))"
        }
        switch phase {
        case .loading:
            return nil
        case .failed:
            return "Keine Verbindung zum EMS"
        case .connectionLost:
            return ["Verbindung unterbrochen", stand].compactMap { $0 }.joined(separator: " · ")
        case .stale:
            return [
                "Messwerte veraltet",
                measuredAt.map { "Stand \(Freshness.clock($0, zone: zone, now: now))" },
                staleSources.isEmpty ? nil : staleSources.joined(separator: ", "),
            ].compactMap { $0 }.joined(separator: " · ")
        case .fresh:
            guard showFresh else { return nil }
            if let m = measuredAt { return "Messwerte von \(Freshness.clock(m, zone: zone, now: now, seconds: true))" }
            if let r = receivedAt { return "Zuletzt abgerufen \(Freshness.clock(r, zone: zone, now: now, seconds: true))" }
            return nil
        }
    }
}

/// "Neuester Abruf gewinnt": überlappende Abrufe (Polling + manuelles Aktualisieren + Antwort
/// auf Speichern) dürfen den sichtbaren Zustand nicht mit einer älteren Antwort überschreiben.
/// Nur vom MainActor benutzen.
public final class LatestWins {
    private var started: Int64 = 0
    private var applied: Int64 = 0

    public init() {}

    /// Neuen Abruf anmelden, liefert dessen Nummer.
    public func begin() -> Int64 {
        started += 1
        return started
    }

    /// Darf das Ergebnis (Erfolg oder Fehler) von [ticket] angezeigt werden? Merkt es sich dann.
    public func accept(_ ticket: Int64) -> Bool {
        if ticket <= applied { return false }
        applied = ticket
        return true
    }

    /// Wert von außen (z. B. Antwort auf Speichern): ist neuer als alles bisher Gestartete.
    @discardableResult
    public func override() -> Int64 {
        let ticket = begin()
        applied = ticket
        return ticket
    }
}
