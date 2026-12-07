import Foundation

/// Ladezustand eines Ladepunkts – nur aus gemeldeter Telemetrie und dem Zustand der Regelung,
/// nie aus dem konfigurierten Lademodus. Gleiche Regeln wie das Web-Dashboard
/// (ems-stack app/static/charge-state.js).
public enum ChargeKind: Sendable {
    case charging, paused, window, waiting, limited, blocked, noVehicle, idle, offline, unknown
}

public struct ChargeState: Equatable, Sendable {
    public let kind: ChargeKind
    public let label: String
    public let powerW: Double?
    public let detail: String?

    public init(kind: ChargeKind, label: String, powerW: Double?, detail: String? = nil) {
        self.kind = kind
        self.label = label
        self.powerW = powerW
        self.detail = detail
    }
}

public enum ChargeStates {
    /// Wie FLOW_NOISE_W im Web-Dashboard: darunter gilt eine Leistung als "steht".
    public static let chargingMinW = 30.0
    /// Wie STALE_AFTER_S im Web-Dashboard (ems-stack PR #26).
    public static let staleAfterS = 30.0

    private static let limit14a = "Durch §14a begrenzt"
    private static let limitGrid = "Durch Hausanschluss-Limit begrenzt"

    private static func circuitLimit(_ st: ChargePointStatus) -> String? {
        guard st.limitedBy == "circuit" else { return nil }
        return "Durch Stromkreis \(st.limitedNode ?? "") begrenzt".replacingOccurrences(of: "  ", with: " ")
    }

    private static func capped14a(_ p: ChargePoint, _ lm: LoadManagementStatus?) -> Bool {
        let st = p.status
        if st.limitedBy == "14a" || st.note?.contains("§14a") == true { return true }
        guard let lm, lm.active, let entry = lm.devices[p.wallboxId] else { return false }
        return entry["type"]?.stringValue == "wallbox"
    }

    /// - Parameters:
    ///   - ageS: Alter der Ladepunkt-Telemetrie in Sekunden, nil = unbekannt
    ///   - windowActive: Octopus-Ladefenster des zugeordneten Fahrzeugs läuft gerade
    public static func of(_ p: ChargePoint, ageS: Double?, windowActive: Bool = false,
                          lm: LoadManagementStatus? = nil) -> ChargeState {
        let st = p.status
        let power = st.powerW
        func state(_ kind: ChargeKind, _ label: String, _ detail: String? = nil) -> ChargeState {
            ChargeState(kind: kind, label: label, powerW: power, detail: detail)
        }
        if st.online == false { return state(.offline, "Wallbox nicht erreichbar", st.note) }
        guard st.online == true, let ageS else {
            return state(.unknown, "Ladestatus unbekannt", "Noch keine Messwerte der Wallbox")
        }
        if ageS > staleAfterS { return state(.unknown, "Ladestatus unbekannt", "Messwerte veraltet") }
        let is14a = capped14a(p, lm)
        // Vom Nutzer pausiert: Vorrang vor jeder Regelung (ems-stack app/core/charge_pause.py)
        if let pause = st.paused {
            if let power, power >= chargingMinW {
                return state(.charging, "Lädt noch", "Pause angefordert, Wallbox hat noch nicht gestoppt")
            }
            return state(.paused, "Pausiert", pause.reason)
        }
        if let power, power >= chargingMinW {
            let limit: String?
            if is14a {
                limit = limit14a
            } else if st.limitedBy == "grid_limit" {
                limit = limitGrid
            } else {
                limit = circuitLimit(st)
            }
            return state(.charging, "Lädt", limit)
        }
        if st.vehicleConnected == false { return state(.noVehicle, "Kein Fahrzeug verbunden") }
        if is14a { return state(.limited, limit14a) }
        if st.limitedBy == "grid_limit" { return state(.limited, limitGrid) }
        if let c = circuitLimit(st) { return state(.limited, c) }
        if st.effectiveMode == "off" && st.released == false { return state(.blocked, "Laden gesperrt") }
        if st.limitedBy == "surplus" { return state(.waiting, "Wartet auf PV-Überschuss") }
        if st.limitedBy == "priority" { return state(.waiting, "Wartet: anderes Fahrzeug hat Vorrang") }
        if windowActive {
            return state(.window, "Ladefenster aktiv",
                         power == nil ? "Wallbox meldet keine Leistung" : "Wallbox lädt gerade nicht")
        }
        if power == nil { return state(.unknown, "Ladestatus unbekannt", "Wallbox meldet keine Leistung") }
        if st.vehicleConnected == true { return state(.idle, "Fahrzeug verbunden, lädt nicht") }
        return state(.idle, "Lädt nicht")
    }

    /// Gespeicherte Konfiguration noch nicht von der Regelung übernommen?
    /// [savedAtTick] = updated_at der Regelung in der Antwort auf das Speichern.
    public static func pending(_ p: ChargePoint, overviewUpdatedAt: String?, savedAtTick: String?, saved: Bool) -> Bool {
        if let applied = p.status.mode, applied != p.config.mode { return true }
        return saved && savedAtTick == overviewUpdatedAt
    }
}

/// Octopus-Planung, mit Fehlern getrennt von "nichts geplant" (wie octopusWindowState im Web).
public enum OctopusWindows: Equatable, Sendable {
    /// Status nicht abrufbar oder Geräte/Planung nicht abrufbar.
    case error(String)
    case notConfigured
    case plan(Plan)

    public struct Plan: Equatable, Sendable {
        public let next: DispatchWindow?
        public let nextDevice: OctopusDevice?
        public let active: Bool
        public let activeDeviceIds: Set<String>
        /// Abruf gestört, gezeigte Planung evtl. nicht aktuell
        public let degraded: String?
    }

    static let failedStates: Set<String> = ["error", "rate_limited", "auth_failed"]

    public var planValue: Plan? {
        if case .plan(let p) = self { return p }
        return nil
    }

    public static func of(_ status: OctopusStatus?, _ devices: OctopusDevices?, now: Date = Date()) -> OctopusWindows {
        guard let status else { return .error("Octopus-Status nicht abrufbar") }
        if !status.configured { return .notConfigured }
        let failed = status.state.map { failedStates.contains($0) } ?? false
        guard let devices else {
            return .error((failed ? status.lastError : nil) ?? "Ladefenster nicht abrufbar")
        }
        var next: DispatchWindow?
        var nextDevice: OctopusDevice?
        var nextStart: Date?
        var active = Set<String>()
        for d in devices.devices {
            for w in d.planned {
                guard let start = parseIso(w.start), let end = parseIso(w.end) else { continue }
                if !(end > now) { continue }
                if !(start > now) { active.insert(d.id) }
                if nextStart == nil || start < nextStart! {
                    next = w
                    nextDevice = d
                    nextStart = start
                }
            }
        }
        // Abruf gestört (gesamt oder für ein Gerät): alte Fenster kennzeichnen, leerer Plan = unbekannt
        let deviceError = devices.devices.first { $0.dispatchError != nil || $0.dispatchStale }
        var degraded: String?
        if failed || devices.devicesStale || devices.dispatchesStale || deviceError != nil {
            degraded = status.lastError ?? deviceError?.dispatchError ?? "Octopus-Abruf gestört, Planung evtl. nicht aktuell"
        }
        let isActive = nextStart.map { !($0 > now) } ?? false
        return .plan(Plan(next: next, nextDevice: nextDevice, active: isActive, activeDeviceIds: active, degraded: degraded))
    }

    static func parseIso(_ iso: String) -> Date? { EMSTime.parse(iso) }
}
