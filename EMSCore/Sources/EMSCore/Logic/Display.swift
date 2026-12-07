import Foundation

/// Anzeige-Formate der Oberfläche (wie fmtPower/fmtKwh/… in Components.kt der Android-App).
public extension Fmt {
    static func power(_ w: Double?) -> String {
        guard let w else { return "–" }
        return abs(w) >= 1000 ? fixed(w / 1000, 2) + " kW" : fixed(w, 0) + " W"
    }

    static func kwh(_ v: Double?) -> String { v.map { fixed($0, 1) + " kWh" } ?? "–" }

    static func percent(_ p: Double?) -> String { p.map { fixed($0, 0) + " %" } ?? "–" }

    static func ct(_ v: Double?) -> String { v.map { fixed($0, 1) + " ct/kWh" } ?? "–" }

    static func eur(_ v: Double?) -> String { v.map { fixed($0, 2) + " €" } ?? "–" }

    /// "1,5 h" bzw. ab zwei Tagen "3 Tage"
    static func hours(_ h: Double) -> String { h < 48 ? fixed(h, 1) + " h" : fixed(h / 24, 0) + " Tage" }

    /// ISO-Zeit -> "HH:mm" in [zone] (ohne Zeitzone = UTC, Projektkonvention im EMS).
    static func time(_ iso: String?, zone: TimeZone = .current) -> String {
        EMSTime.parse(iso).map { EMSTime.clock($0, zone: zone) } ?? "–"
    }

    /// ISO-Zeit -> "Mo. 07.12. 07:00"
    static func dateTime(_ iso: String?, zone: TimeZone = .current) -> String {
        guard let d = EMSTime.parse(iso) else { return "–" }
        let p = EMSTime.parts(d, zone: zone)
        return "\(EMSTime.weekdayShort[p.weekday]) \(pad2(p.day)).\(pad2(p.month)). \(pad2(p.hour)):\(pad2(p.minute))"
    }

    static func window(_ start: String, _ end: String, zone: TimeZone = .current) -> String {
        "\(dateTime(start, zone: zone)) – \(time(end, zone: zone))"
    }
}

public extension ChargeStates {
    /// Alter der Ladepunkt-Telemetrie: age_s (neuere EMS), sonst aus updated_at.
    static func telemetryAgeS(_ c: ChargingOverview, receivedAt: Date?) -> Double? {
        if let a = c.ageS { return a }
        guard let at = EMSTime.parse(c.updatedAt) else { return nil }
        return max((receivedAt ?? Date()).timeIntervalSince(at), 0)
    }

    static func text(_ s: ChargeState) -> String {
        s.kind == .charging ? "Lädt mit \(Fmt.power(s.powerW))" : s.label
    }
}

/// Octopus-Status und -Planung; devices nil = nicht konfiguriert oder Abruf fehlgeschlagen.
public struct OctopusSnapshot: Equatable, Sendable {
    public let status: OctopusStatus?
    public let devices: OctopusDevices?
    public var devicesError: String? = nil
}

public extension EmsApi {
    /// GET /api/v1/charging, nil = älteres EMS ohne Ladeplanung (404).
    func loadChargingOverview() async throws -> ChargingOverview? {
        do {
            return try await get("/api/v1/charging", as: ChargingOverview.self)
        } catch let e as ApiException where e.code == 404 {
            return nil
        }
    }

    func loadOctopusSnapshot() async throws -> OctopusSnapshot {
        let status: OctopusStatus
        do {
            status = try await get("/api/v1/octopus/status", as: OctopusStatus.self)
        } catch let e as ApiException where e.code == 404 {
            return OctopusSnapshot(status: OctopusStatus(configured: false), devices: nil)
        }
        guard status.configured else { return OctopusSnapshot(status: status, devices: nil) }
        do {
            return OctopusSnapshot(status: status, devices: try await get("/api/v1/octopus/devices", as: OctopusDevices.self))
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            return OctopusSnapshot(status: status, devices: nil, devicesError: error.localizedDescription)
        }
    }
}
