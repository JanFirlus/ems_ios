import Foundation

// Entwürfe, Texte und Aufrufe des Laden-Tabs (wie ChargingScreen.kt / DeparturesScreen.kt der
// Android-App). Reine Logik hier, damit sie ohne Oberfläche testbar ist.

public extension ChargeView.Plan {
    init(kind: ChargeView.PlanKind, label: String, stale: Bool = false, next: DispatchWindow? = nil,
         device: OctopusDevice? = nil, error: String? = nil) {
        self.kind = kind
        self.label = label
        self.stale = stale
        self.next = next
        self.device = device
        self.error = error
    }
}

public extension ChargeView {
    /// Wirksamer Zustand der Regelung (vom letzten Durchlauf übernommen), nicht die gespeicherte Konfiguration.
    static func effective(_ p: ChargePoint, modes: [ChargeModeOption] = []) -> String? {
        let st = p.status
        if st.online == false { return nil }
        let applied = st.mode ?? p.config.mode
        if st.paused != nil { return "Modus ruht während der Pause, danach regelt der Ladepunkt wieder so" }
        var parts: [String] = []
        if applied == "manual" {
            parts.append("EMS regelt nicht")
        } else if let eff = st.effectiveMode {
            parts.append("Wirksam: " + ChargeModes.effectiveLabel(modes, eff))
        } else if applied == "auto" {
            parts.append("Automatik wartet auf Prognose")
        }
        if applied != "manual", let a = st.targetAmps {
            parts.append("Soll \(a) A" + (st.phases.map { " (\($0)-phasig)" } ?? ""))
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// Octopus-/Kraken-Gerätestatus lesbar (wie im Web-Dashboard), unbekannte Werte roh.
    static func octopusStateLabel(_ state: String?) -> String? {
        switch state {
        case nil: return nil
        case "SMART_CONTROL_CAPABLE": return "Bereit für Smart Charging"
        case "SMART_CONTROL_IN_PROGRESS": return "Smart Charging aktiv"
        case "SMART_CONTROL_NOT_AVAILABLE": return "Smart Charging nicht verfügbar"
        case "SMART_CONTROL_OFF": return "Smart Charging aus"
        case "BOOSTING", "BOOST_CHARGING": return "Boost lädt"
        case "AUTHENTICATION_PENDING": return "Anmeldung ausstehend"
        case "AUTHENTICATION_FAILED": return "Anmeldung fehlgeschlagen"
        case "LOST_CONNECTION": return "Verbindung verloren"
        case "RETIRED": return "Abgemeldet"
        default: return state
        }
    }

    static func deviceName(_ d: OctopusDevice) -> String { d.name ?? d.model ?? d.id }

    /// Ladeplanung eines Ladepunkts für die Karte: Octopus konfiguriert -> Plan des Geräts,
    /// Octopus nicht abrufbar und Gerät zugeordnet -> "unbekannt", sonst nil.
    static func pointPlan(_ p: ChargePoint, octopus: OctopusSnapshot?, octopusError: String?) -> Plan? {
        let id = effectiveOctopusId(p)
        if let status = octopus?.status, status.configured {
            return plan(id, status, octopus?.devices)
        }
        if octopus == nil, let octopusError, id != nil {
            return Plan(kind: .unknown, label: unknownLabel, stale: true, error: octopusError)
        }
        return nil
    }
}

/// Entwurf des Hausanschluss-Limits (Texteingaben roh, damit Zwischenstände erlaubt sind).
public struct GridDraft: Equatable, Sendable {
    public let base: GridLimitConfig
    public var enabled: Bool
    public var fuse: String
    public var phases: Int
    public var margin: String

    public init(_ c: GridLimitConfig) {
        base = c
        enabled = c.enabled
        fuse = String(c.mainFuseAmps)
        phases = c.phases
        margin = String(Fmt.roundInt(c.marginW))
    }

    public var fuseA: Int? { Int(fuse).flatMap { (6...250).contains($0) ? $0 : nil } }
    public var marginW: Int? { Int(margin).flatMap { (0...50_000).contains($0) ? $0 : nil } }
    public var valid: Bool { fuseA != nil && marginW != nil }

    /// Wirksames Limit in W, nil = Eingabe ungültig.
    public var effectiveW: Double? {
        guard let f = fuseA, let m = marginW else { return nil }
        return max(0, Double(f * phases) * 230 - Double(m))
    }

    public var changed: Bool {
        enabled != base.enabled || Int(fuse) != base.mainFuseAmps || phases != base.phases
            || Int(margin) != Fmt.roundInt(base.marginW)
    }

    public var body: GridLimitConfig? {
        guard let f = fuseA, let m = marginW else { return nil }
        return GridLimitConfig(enabled: enabled, mainFuseAmps: f, phases: phases, marginW: Double(m),
                               maxUnbalanceA: base.maxUnbalanceA)
    }
}

/// Formular-Zustand einer Abfahrt (neu oder bearbeiten).
public struct DepartureDraft: Equatable, Sendable {
    public var id: String?
    public var vehicleId: String
    public var kind = "weekly"
    public var weekdays: Set<Int> = [0, 1, 2, 3, 4]
    public var time = "07:00"
    public var date: LocalDate
    public var targetSoc = 80.0
    public var label = ""
    public var enabled = true

    public init(id: String? = nil, vehicleId: String, today: LocalDate = LocalDate.today(in: Departures.zone)) {
        self.id = id
        self.vehicleId = vehicleId
        date = today.plusDays(1)
    }

    public static func of(_ d: Departure, today: LocalDate = LocalDate.today(in: Departures.zone)) -> DepartureDraft {
        var r = DepartureDraft(id: d.id, vehicleId: d.vehicleId, today: today)
        r.kind = d.kind
        r.weekdays = d.weekdays.isEmpty ? [0, 1, 2, 3, 4] : Set(d.weekdays)
        let at = Departures.parse(d.at)
        if d.kind == "once" {
            r.time = at.map { EMSTime.clock($0, zone: Departures.zone) } ?? "07:00"
        } else {
            r.time = d.time ?? "07:00"
        }
        if let at { r.date = EMSTime.localDate(at, zone: Departures.zone) }
        r.targetSoc = d.targetSoc
        r.label = d.label ?? ""
        r.enabled = d.enabled
        return r
    }

    public var valid: Bool { Departures.parseTime(time) != nil && (kind == "once" || !weekdays.isEmpty) }

    public var body: DepartureIn {
        DepartureIn(
            vehicleId: vehicleId, kind: kind,
            at: kind == "once" ? Departures.parseTime(time).map { Departures.localIso(date, $0) } : nil,
            weekdays: kind == "weekly" ? weekdays.sorted() : nil,
            time: kind == "weekly" ? time : nil,
            targetSoc: Double(Fmt.roundInt(targetSoc)), enabled: enabled,
            label: label.nonBlank.map { $0.trimmed }
        )
    }
}

/// Eingaben "Wie wird gerechnet?" der Abfahrtszeiten.
public struct DepartureConfigDraft: Equatable, Sendable {
    public var buffer: String
    public var factor: String
    public var hold: String
    public var care: String
    public var window: Double
    public let base: DepartureConfig

    public init(_ c: DepartureConfig) {
        base = c
        buffer = String(c.bufferMin)
        factor = Fmt.plain(c.safetyFactor).replacingOccurrences(of: ".", with: ",")
        hold = c.holdMode
        care = c.careSoc.map { String(Fmt.roundInt($0)) } ?? ""
        window = c.careWindowH
    }

    private static func dec(_ s: String) -> Double? { Double(s.trimmed.replacingOccurrences(of: ",", with: ".")) }

    public var bufferV: Int? { Int(buffer.trimmed).flatMap { (0...600).contains($0) ? $0 : nil } }
    public var factorV: Double? { Self.dec(factor).flatMap { (1.0...3.0).contains($0) ? $0 : nil } }
    public var careV: Double? { care.nonBlank == nil ? nil : Self.dec(care).flatMap { (50.0...100.0).contains($0) ? $0 : nil } }
    public var valid: Bool { bufferV != nil && factorV != nil && (care.nonBlank == nil || careV != nil) }

    /// care_soc null muss mitgehen (Akkuschonung aus), daher JSON von Hand.
    public var body: JSONObject? {
        guard let b = bufferV, let f = factorV, valid else { return nil }
        return [
            "buffer_min": .number(Double(b)),
            "safety_factor": .number(f),
            "hold_mode": .string(hold),
            "care_soc": careV.map { .number($0) } ?? .null,
            "efficiency": .number(base.efficiency),
            "care_window_h": .number(window),
        ]
    }
}

public extension Fmt {
    /// Zahl ohne überflüssige Nachkommastellen mit Punkt (wie Double.toString in Kotlin: 1.0, 1.25).
    static func plain(_ v: Double) -> String {
        if v == v.rounded() && abs(v) < 1e15 { return String(Int(v)) + ".0" }
        return String(v)
    }
}

// MARK: - Aufrufe

public extension EmsApi {
    static func pathEnc(_ s: String) -> String { Billing.enc(s) }

    /// Fahrzeuge für "Laden freigeben für …"; leer bei EMS ohne Fahrzeugverwaltung (404).
    func loadVehicles() async throws -> [Vehicle] {
        do {
            return try await get("/api/v1/vehicles", as: [Vehicle].self)
        } catch let e as ApiException where e.code == 404 {
            return []
        }
    }

    /// Abfahrtszeiten; nil = Modul aus oder EMS ohne Abfahrtszeiten (404).
    func loadDepartures() async throws -> DeparturesOverview? {
        do {
            return try await get("/api/v1/departures", as: DeparturesOverview.self)
        } catch let e as ApiException where e.code == 404 {
            return nil
        }
    }

    func saveChargePoint(_ wallboxId: String, _ config: ChargePointConfig) async throws -> ChargingOverview {
        try await send("PUT", "/api/v1/charging/points/" + EmsApi.pathEnc(wallboxId), body: config)
    }

    /// action "pause" oder "resume", until "unplug" / "manual".
    func pauseCharging(_ wallboxId: String, action: String, until: String) async throws -> ChargingOverview {
        try await send("POST", "/api/v1/charging/points/\(EmsApi.pathEnc(wallboxId))/\(action)",
                       body: ChargePauseRequest(until: until))
    }

    func setSessionVehicle(sessionId: String, vehicleId: String) async throws {
        _ = try await request("PUT", "/api/v1/vehicles/sessions/" + EmsApi.pathEnc(sessionId),
                              body: try EmsApi.encoder.encode(SessionVehicleRequest(vehicleId: vehicleId)))
    }

    func saveGridLimit(_ c: GridLimitConfig) async throws -> ChargingOverview {
        try await send("PUT", "/api/v1/charging/grid-limit", body: c)
    }

    func savePlanPriority(_ c: PlanPriorityConfig) async throws -> ChargingOverview {
        try await send("PUT", "/api/v1/charging/plan-priority", body: c)
    }

    func saveBatterySupport(_ c: BatterySupportConfig) async throws -> ChargingOverview {
        try await send("PUT", "/api/v1/charging/battery", body: c)
    }

    /// Octopus-Gerät steuern: path "smart-charging", "boost" oder "charge-target".
    func octopusDevice(_ deviceId: String, _ path: String, _ body: JSONObject) async throws {
        _ = try await sendRaw("POST", "/api/v1/octopus/devices/\(EmsApi.pathEnc(deviceId))/\(path)", body: body)
    }

    func saveDeparture(_ d: DepartureDraft) async throws -> DeparturesOverview {
        if let id = d.id {
            return try await send("PUT", "/api/v1/departures/" + EmsApi.pathEnc(id), body: d.body)
        }
        return try await send("POST", "/api/v1/departures", body: d.body)
    }

    func deleteDeparture(_ id: String) async throws -> DeparturesOverview {
        let data = try await request("DELETE", "/api/v1/departures/" + EmsApi.pathEnc(id))
        return try EmsApi.decoder.decode(DeparturesOverview.self, from: data)
    }

    func saveDepartureConfig(_ body: JSONObject) async throws -> DeparturesOverview {
        let data = try await sendRaw("PUT", "/api/v1/departures/config", body: body)
        return try EmsApi.decoder.decode(DeparturesOverview.self, from: data)
    }
}
