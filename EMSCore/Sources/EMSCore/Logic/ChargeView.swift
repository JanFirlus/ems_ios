import Foundation

/// Ladeansicht je Wallbox: welches Fahrzeug steht dort, welches Octopus-Fenster gehört dazu und
/// in welchem Zustand ist dessen Planung. Gleiche Regeln wie das Web-Dashboard
/// (ems-stack app/static/charge-state.js: effectiveOctopusId, vehicleIdentity, vehiclePlanState).
public enum ChargeView {
    /// Octopus-Gerät, das gerade zu diesem Ladepunkt gehört. Neuere EMS liefern es im Status
    /// (erkanntes Fahrzeug vor Ladepunkt-Konfiguration); ein explizites "kein Gerät" bleibt nil.
    /// Nur ältere EMS ohne status.octopus_source fallen auf die Konfiguration zurück.
    public static func effectiveOctopusId(_ p: ChargePoint) -> String? {
        p.status.octopusSource != nil ? p.status.octopusDeviceId : p.config.octopusDeviceId
    }

    public static let octopusSourceLabels = ["vehicle": "erkanntes Fahrzeug", "charge_point": "Standard am Ladepunkt"]

    public enum VehicleKind: Sendable { case detected, pending, unknown, noVehicle }

    public struct Identity: Equatable, Sendable {
        public let kind: VehicleKind
        public let label: String
        public var detail: String? = nil
        public var canCancel: Bool = false
    }

    /// Wer steht an der Wallbox? nil = EMS ohne Fahrzeugverwaltung.
    public static func identity(_ p: ChargePoint) -> Identity? {
        guard let v = p.vehicle else { return nil }
        if v.sessionId != nil, let name = v.vehicleName {
            return Identity(kind: .detected, label: name,
                            detail: v.identifiedBy.map { "erkannt über \(VehicleRelease.sourceLabels[$0] ?? $0)" })
        }
        if let pr = v.pending {
            let name = pr.vehicleName ?? "?"
            let detail = pr.connected ? "wird an der Wallbox gesetzt …" : "aufs Anstecken, noch \((pr.expiresInS + 59) / 60) min"
            return Identity(kind: .pending, label: "Freigabe für \(name) wartet", detail: detail, canCancel: true)
        }
        if v.sessionId != nil {
            return Identity(kind: .unknown, label: "Unbekanntes Fahrzeug",
                            detail: v.cardIndex.map { "Karte \($0 + 1)" } ?? "keine Karte erkannt")
        }
        if p.status.vehicleConnected == true { return Identity(kind: .unknown, label: "Unbekanntes Fahrzeug") }
        return Identity(kind: .noVehicle, label: "Kein Fahrzeug angesteckt")
    }

    public enum PlanKind: Sendable { case active, planned, noWindow, unknown, noneAssigned }

    public struct Plan: Equatable, Sendable {
        public let kind: PlanKind
        public let label: String
        /// Fenster stammen aus einem älteren, gestörten Abruf.
        public var stale: Bool = false
        public var next: DispatchWindow? = nil
        public var device: OctopusDevice? = nil
        public var error: String? = nil

        public init(kind: PlanKind, label: String, stale: Bool = false, next: DispatchWindow? = nil,
                    device: OctopusDevice? = nil, error: String? = nil) {
            self.kind = kind
            self.label = label
            self.stale = stale
            self.next = next
            self.device = device
            self.error = error
        }
    }

    public static let unknownLabel = "Ladeplanung derzeit unbekannt"

    /// Ladeplanung eines Octopus-Geräts: aktiv / nächstes Fenster / erfolgreicher leerer Abruf
    /// ("Kein Ladefenster geplant") / gestörter Abruf ohne Fenster ("Ladeplanung derzeit unbekannt").
    public static func plan(_ deviceId: String?, _ status: OctopusStatus?, _ devices: OctopusDevices?, now: Date = Date()) -> Plan {
        guard let deviceId else { return Plan(kind: .noneAssigned, label: "Kein Octopus-Gerät zugeordnet") }
        guard let status, let devices else { return Plan(kind: .unknown, label: unknownLabel, stale: true) }
        guard let device = devices.devices.first(where: { $0.id == deviceId }) else {
            return Plan(kind: .unknown, label: unknownLabel, stale: true, error: "Octopus-Gerät nicht im Konto gefunden")
        }
        let failed = status.state.map { OctopusWindows.failedStates.contains($0) } ?? false
        let stale = failed || devices.dispatchesStale || device.dispatchStale || device.dispatchError != nil
        let error = device.dispatchError ?? (failed ? status.lastError : nil)
        let upcoming = device.planned.compactMap { w -> (DispatchWindow, Date)? in
            guard let start = EMSTime.parse(w.start), let end = EMSTime.parse(w.end), end > now else { return nil }
            return (w, start)
        }.sorted { $0.1 < $1.1 }
        guard let (first, start) = upcoming.first else {
            return stale
                ? Plan(kind: .unknown, label: unknownLabel, stale: true, device: device, error: error)
                : Plan(kind: .noWindow, label: "Kein Ladefenster geplant", device: device)
        }
        let active = !(start > now) || device.dispatchActive
        return Plan(kind: active ? .active : .planned, label: active ? "Ladefenster aktiv" : "Nächstes Ladefenster",
                    stale: stale, next: first, device: device, error: error)
    }

    /// Fahrzeugkarte: "Lädt mit …" nur, wenn ein Ladepunkt mit diesem Gerät frisch Leistung meldet.
    public static func chargingPowerFor(_ deviceId: String, _ points: [ChargePoint], ageS: Double?,
                                        lm: LoadManagementStatus? = nil) -> Double? {
        for p in points where effectiveOctopusId(p) == deviceId {
            let s = ChargeStates.of(p, ageS: ageS, lm: lm)
            if s.kind == .charging, let w = s.powerW { return w }
        }
        return nil
    }

    /// Fahrzeugauswahl für die Freigabe: bei mehreren Fahrzeugen nichts vorbelegen.
    public static func releaseChoice(_ cars: [Vehicle], _ chosenId: String?) -> Vehicle? {
        cars.first { $0.id == chosenId } ?? (cars.count == 1 ? cars[0] : nil)
    }
}
