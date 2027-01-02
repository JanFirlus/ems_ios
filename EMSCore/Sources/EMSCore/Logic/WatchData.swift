import Foundation

/// Stand der Uhren-App und ihrer Komplikation (Port von WidgetData.kt, SnapshotLoader.kt und WatchLines.kt,
/// ohne die Octopus-Teile, die auch die Android-Uhr nicht zeigt). Angezeigt wird immer der letzte gute Stand.
public struct WatchSnapshot: Codable, Equatable, Sendable {
    /// Letzter erfolgreicher Abruf, nil = noch nie.
    public var updatedAt: Date?
    /// Letzter Abruf ist fehlgeschlagen, die Werte sind dann von [updatedAt].
    public var error: String?
    public var loggedIn: Bool
    /// nil = EMS liefert keine Live-Werte.
    public var energy: WatchEnergy?
    /// nil = Fahrzeuge nicht abrufbar, leer = keine angelegt.
    public var vehicles: [WatchVehicle]?
    /// Demo-Server: nur anzeigen, keine Aktionen anbieten.
    public var demo: Bool

    public init(updatedAt: Date? = nil, error: String? = nil, loggedIn: Bool = true, energy: WatchEnergy? = nil,
                vehicles: [WatchVehicle]? = nil, demo: Bool = false) {
        self.updatedAt = updatedAt
        self.error = error
        self.loggedIn = loggedIn
        self.energy = energy
        self.vehicles = vehicles
        self.demo = demo
    }
}

/// Momentanwerte. Akku: + lädt, − entlädt. Netz: + Bezug, − Einspeisung.
public struct WatchEnergy: Codable, Equatable, Sendable {
    public var pvW: Double?
    public var houseW: Double?
    public var gridW: Double?
    public var batteryW: Double?
    public var batterySoc: Double?
    /// EMS meldet veraltete Messwerte (Gerät antwortet nicht).
    public var stale: Bool

    public init(pvW: Double? = nil, houseW: Double? = nil, gridW: Double? = nil, batteryW: Double? = nil,
                batterySoc: Double? = nil, stale: Bool = false) {
        self.pvW = pvW
        self.houseW = houseW
        self.gridW = gridW
        self.batteryW = batteryW
        self.batterySoc = batterySoc
        self.stale = stale
    }
}

public struct WatchVehicle: Codable, Equatable, Sendable, Identifiable {
    public enum Action: Sendable { case start, pause, resume }

    public var id: String
    public var name: String
    public var soc: Double?
    /// Hochgerechnet seit dem letzten Abruf (Anzeige "~62 %").
    public var socEstimated: Bool
    public var charging: Bool
    public var powerW: Double?
    public var chargePoint: String?
    /// Wallbox-ID dieses Ladepunkts (für Start und Stopp).
    public var chargePointId: String?
    public var connected: Bool
    public var paused: Bool
    /// Laden im Auto starten geht (Hersteller-API).
    public var canStart: Bool

    public init(id: String, name: String, soc: Double? = nil, socEstimated: Bool = false, charging: Bool = false,
                powerW: Double? = nil, chargePoint: String? = nil, chargePointId: String? = nil,
                connected: Bool = false, paused: Bool = false, canStart: Bool = false) {
        self.id = id
        self.name = name
        self.soc = soc
        self.socEstimated = socEstimated
        self.charging = charging
        self.powerW = powerW
        self.chargePoint = chargePoint
        self.chargePointId = chargePointId
        self.connected = connected
        self.paused = paused
        self.canStart = canStart
    }

    /// Start/Stopp-Knopf, nil = keiner (Auto steckt nicht).
    public var action: Action? {
        if chargePointId == nil || !connected { return nil }
        if paused { return .resume }
        if charging { return .pause }
        return canStart ? .start : .pause
    }

    public var socText: String { (socEstimated && soc != nil ? "~" : "") + Fmt.percent(soc) }

    public var title: String { soc == nil ? name : "\(name) · \(socText)" }

    /// "lädt 11,0 kW · Garage", "steckt an Garage" oder nil.
    public var detail: String? {
        if charging {
            return ["lädt" + (powerW.map { " " + WatchLines.power($0) } ?? ""), chargePoint].compactMap { $0 }.joined(separator: " · ")
        }
        guard let chargePoint else { return nil }
        return (paused ? "gestoppt an " : "steckt an ") + chargePoint
    }
}

// MARK: - Antworten des EMS (Ausschnitt)

/// GET /api/v1/vehicles/summary
struct ChargingSummary: Decodable, Sendable {
    struct Item: Decodable, Sendable {
        let id: String
        let name: String
        let enabled: Bool?
        let soc_percent: Double?
        let soc_estimated: Bool?
        let charge_point_id: String?
        let charge_point_name: String?
        let charging: Bool?
        let power_w: Double?
    }

    let vehicles: [Item]
}

/// GET /api/v1/vehicles, nur was die Uhr braucht.
struct WatchVehicleInfo: Decodable, Sendable {
    let id: String
    let name: String
    let enabled: Bool?
    let soc_percent: Double?
    let soc_estimated: Bool?
    let api_provider: String?
    let live: JSONValue?
}

// MARK: - Zusammenführen und Abrufen

enum WatchData {
    static func energy(_ f: EnergyFlow) -> WatchEnergy? {
        guard EnergyFlows.hasValues(f) else { return nil }
        return WatchEnergy(pvW: f.pvProductionW, houseW: f.houseConsumptionW, gridW: EnergyFlows.gridNetW(f),
                           batteryW: f.batteryPowerW, batterySoc: f.batterySocPercent,
                           stale: f.stale || !f.staleSources.isEmpty)
    }

    static func vehicles(_ summary: ChargingSummary, list: [WatchVehicleInfo]?, overview: ChargingOverview?) -> [WatchVehicle] {
        summary.vehicles.filter { $0.enabled ?? true }.map { v in
            let info = list?.first { $0.id == v.id }
            let point = overview?.points.first { v.charge_point_id != nil && $0.wallboxId == v.charge_point_id }
                ?? overview?.points.first { $0.vehicle?.vehicleId == v.id }
            let connected = point?.status.vehicleConnected == true
            return WatchVehicle(
                id: v.id, name: v.name, soc: v.soc_percent, socEstimated: v.soc_estimated ?? false,
                charging: v.charging ?? false, powerW: v.power_w,
                chargePoint: v.charge_point_name ?? (connected ? point?.name : nil), chargePointId: point?.wallboxId,
                connected: connected, paused: point?.status.paused != nil,
                canStart: info?.api_provider != nil && info?.live.map(acceptsCommands) == true)
        }
    }

    /// Die meisten Hersteller erlauben nur das Lesen. Ältere EMS melden das nicht.
    private static func acceptsCommands(_ live: JSONValue) -> Bool {
        live != .null && live["supports_commands"] != .bool(false)
            && live["error_type"]?.stringValue != VehicleAccess.pausedType
    }

    /// Rückfall für EMS ohne /vehicles/summary: nur der Ladestand.
    static func vehicles(_ list: [WatchVehicleInfo]) -> [WatchVehicle] {
        list.filter { $0.enabled ?? true }.map {
            WatchVehicle(id: $0.id, name: $0.name, soc: $0.soc_percent, socEstimated: $0.soc_estimated ?? false)
        }
    }

    /// Fehlgeschlagene Teile behalten die alten Werte; schlägt alles fehl, bleibt auch updatedAt stehen.
    static func merge(_ old: WatchSnapshot, now: Date, energy: Result<WatchEnergy?, Error>,
                      vehicles: Result<[WatchVehicle], Error>) -> WatchSnapshot {
        var new = old
        new.loggedIn = true
        new.error = nil
        var anyOk = false
        switch vehicles {
        case .success(let v): new.vehicles = v; anyOk = true
        case .failure(let e): new.error = errorText(e)
        }
        switch energy {
        case .success(let v): new.energy = v; anyOk = true
        case .failure(let e): new.error = errorText(e)
        }
        if anyOk { new.updatedAt = now }
        return new
    }

    static func errorText(_ e: Error) -> String {
        guard let api = e as? ApiException else { return "Abruf fehlgeschlagen" }
        if api.code >= 500 { return "EMS-Fehler \(api.code)" }
        return api.code == 0 && api.message.hasPrefix(EmsApi.unreachable) ? "keine Verbindung" : "Abruf fehlgeschlagen"
    }
}

public extension EmsApi {
    /// Ein Abruf für Uhren-App und Komplikation: Energie, Fahrzeuge und Ladepunkte.
    func watchSnapshot(old: WatchSnapshot, now: @Sendable () -> Date = { Date() }) async -> WatchSnapshot {
        async let flow = result { try await self.get("/api/v1/energyflow/status", as: EnergyFlow.self) }
        async let overview = result { try await self.get("/api/v1/charging", as: ChargingOverview.self) }
        async let list = result { try await self.get("/api/v1/vehicles", as: [WatchVehicleInfo].self) }
        async let summary = result { try await self.chargingSummary() }

        let known = await list
        let points = try? await overview.get()
        let vehicles: Result<[WatchVehicle], Error> = await summary.flatMap { s in
            if let s { return .success(WatchData.vehicles(s, list: try? known.get(), overview: points)) }
            return known.map(WatchData.vehicles)
        }
        return WatchData.merge(old, now: now(), energy: await flow.map(WatchData.energy), vehicles: vehicles)
    }

    /// Laden im Auto starten (Hersteller-API). Das Auto meldet sich erst später zurück.
    func startVehicle(_ vehicleId: String) async throws {
        try await sendRaw("POST", "/api/v1/vehicles/\(EmsApi.pathEnc(vehicleId))/charging/start")
    }

    /// nil = älteres EMS ohne /vehicles/summary
    private func chargingSummary() async throws -> ChargingSummary? {
        do {
            return try await get("/api/v1/vehicles/summary", as: ChargingSummary.self)
        } catch let e as ApiException where [404, 405, 422].contains(e.code) {
            return nil
        }
    }

    private nonisolated func result<T: Sendable>(_ load: @Sendable () async throws -> T) async -> Result<T, Error> {
        do { return .success(try await load()) } catch { return .failure(error) }
    }
}

// MARK: - Texte

/// Zeilen für Startseite und Komplikation, Texte wie auf der Android-Uhr.
public enum WatchLines {
    public enum Kind: Sendable { case pv, house, grid, battery, car }

    public struct Line: Equatable, Sendable, Identifiable {
        public let kind: Kind
        public let label: String
        public let value: String
        public var id: Kind { kind }
    }

    /// Ab diesem Alter gilt der Stand als veraltet.
    public static let staleAfter: TimeInterval = 40 * 60

    public static func energy(_ e: WatchEnergy) -> [Line] {
        var lines: [Line] = []
        if let w = e.pvW { lines.append(Line(kind: .pv, label: "PV", value: power(w))) }
        if let w = e.houseW { lines.append(Line(kind: .house, label: "Haus", value: power(w))) }
        if let w = e.gridW { lines.append(Line(kind: .grid, label: gridLabel(w), value: power(abs(w) <= EnergyFlows.noiseW ? 0 : abs(w)))) }
        let battery = [e.batterySoc.map { Fmt.percent($0) }, e.batteryW.map(batteryState)].compactMap { $0 }
        if !battery.isEmpty { lines.append(Line(kind: .battery, label: "Akku", value: battery.joined(separator: " · "))) }
        return lines
    }

    /// Das erste ladende Auto, für die Komplikation.
    public static func chargingCar(_ s: WatchSnapshot) -> Line? {
        guard let car = s.vehicles?.first(where: \.charging) else { return nil }
        let value = [car.soc == nil ? nil : car.socText, car.powerW.map(power)].compactMap { $0 }.joined(separator: " · ")
        return Line(kind: .car, label: car.name, value: value.isEmpty ? "lädt" : value)
    }

    /// "Stand 14:05", dazu Fehler oder Alter.
    public static func status(_ s: WatchSnapshot, now: Date, zone: TimeZone = .current) -> String {
        guard s.loggedIn else { return "Am iPhone verbinden: Konto → Apple Watch" }
        guard let at = s.updatedAt else { return s.error.map { "Noch keine Daten · \($0)" } ?? "Wird geladen …" }
        let sameDay = LocalDate.today(in: zone, now: at) == LocalDate.today(in: zone, now: now)
        var text = "Stand " + (sameDay ? EMSTime.clock(at, zone: zone) : EMSTime.dayClock(at, zone: zone))
        if let error = s.error {
            text += " · " + error
        } else {
            if now.timeIntervalSince(at) > staleAfter { text += " · veraltet" }
            if s.energy?.stale == true { text += " · Messwerte alt" }
        }
        return text
    }

    /// Kompakter als Fmt.power: "850 W", "3,2 kW".
    public static func power(_ w: Double) -> String {
        abs(w) >= 1000 ? Fmt.fixed(w / 1000, 1) + " kW" : Fmt.fixed(w, 0) + " W"
    }

    private static func gridLabel(_ w: Double) -> String {
        if w < -EnergyFlows.noiseW { return "Einspeisung" }
        return w > EnergyFlows.noiseW ? "Netzbezug" : "Netz"
    }

    private static func batteryState(_ w: Double) -> String {
        if abs(w) <= EnergyFlows.noiseW { return "Ruhe" }
        return w > 0 ? "lädt \(power(w))" : "entlädt \(power(-w))"
    }
}
