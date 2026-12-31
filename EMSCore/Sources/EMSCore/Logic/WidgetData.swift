import Foundation

/// Daten der iPhone- und iPad-Widgets. Energie und Fahrzeuge kommen aus demselben Stand wie auf der Uhr
/// (WatchSnapshot), dazu Strompreis und Tagesbilanz. Angezeigt wird immer der letzte gute Stand.
public struct WidgetState<Value: Codable & Equatable & Sendable>: Codable, Equatable, Sendable {
    /// Letzter erfolgreicher Abruf, nil = noch nie.
    public var updatedAt: Date?
    /// Letzter Abruf ist fehlgeschlagen, [value] ist dann von [updatedAt].
    public var error: String?
    public var loggedIn: Bool
    public var value: Value?

    public init(updatedAt: Date? = nil, error: String? = nil, loggedIn: Bool = true, value: Value? = nil) {
        self.updatedAt = updatedAt
        self.error = error
        self.loggedIn = loggedIn
        self.value = value
    }
}

// MARK: - Strompreis

/// GET /api/v1/prices, anbieterneutral. [slots] beginnen beim Abruf.
public struct WidgetPrices: Codable, Equatable, Sendable {
    public struct Slot: Codable, Equatable, Sendable {
        public var start: Date
        public var end: Date
        public var ct: Double

        public init(start: Date, end: Date, ct: Double) {
            self.start = start
            self.end = end
            self.ct = ct
        }
    }

    /// Preis beim Abruf. Kann vom Slot abweichen (z. B. Octopus-Ladefenster mit günstigerem Satz fürs Haus).
    public var current: Double?
    public var slots: [Slot]
    /// Ändert sich der Preis über den Tag?
    public var dynamic: Bool

    public init(current: Double?, slots: [Slot], dynamic: Bool) {
        self.current = current
        self.slots = slots
        self.dynamic = dynamic
    }

    /// Preis zum Zeitpunkt [date] ohne neuen Abruf, nil = nicht bekannt.
    public func price(at date: Date, fetchedAt: Date?) -> Double? {
        let slot = slots.first { $0.start <= date && date < $0.end }
        if let slot {
            if let current, let fetchedAt, slot.start <= fetchedAt, fetchedAt < slot.end { return current }
            return slot.ct
        }
        return dynamic ? nil : current
    }

    /// Mittelwert je Stunde ab der laufenden, höchstens [count]. Stunden ohne vollständige Preise am Ende entfallen;
    /// in der laufenden zählt, was noch bekannt ist.
    public func hours(from date: Date, count: Int = 24) -> [Slot] {
        let first = Date(timeIntervalSince1970: (date.timeIntervalSince1970 / 3600).rounded(.down) * 3600)
        var out: [Slot] = []
        for i in 0..<count {
            let start = first.addingTimeInterval(Double(i) * 3600), end = start.addingTimeInterval(3600)
            var seconds = 0.0, sum = 0.0
            for s in slots {
                let overlap = min(s.end, end).timeIntervalSince(max(s.start, start))
                if overlap > 0 { seconds += overlap; sum += overlap * s.ct }
            }
            if seconds <= 0 || i > 0 && seconds < 3599 { if i == 0 { continue } else { break } }
            out.append(Slot(start: start, end: end, ct: sum / seconds))
        }
        return out
    }

    /// Günstigste der nächsten Stunden, nil = Preise schwanken nicht.
    public static func cheapest(_ hours: [Slot]) -> Slot? {
        guard let low = hours.min(by: { $0.ct < $1.ct }), let high = hours.map(\.ct).max(), high - low.ct >= 0.05 else { return nil }
        return low
    }
}

private struct PriceOverview: Decodable, Sendable {
    let current_price_ct_kwh: Double?
    let dynamic: Bool?
    let slots: [PriceSlot]?
}

// MARK: - Tagesbilanz

/// GET /api/v1/energy/summary?period=day, Werte in kWh.
public struct WidgetDay: Codable, Equatable, Sendable {
    /// Ende des Tages, danach ist die Bilanz die von gestern.
    public var end: Date?
    public var pv: Double?
    public var consumption: Double?
    public var gridImport: Double?
    public var gridExport: Double?
    public var autarkyPct: Double?
    public var costEur: Double?

    public init(end: Date? = nil, pv: Double? = nil, consumption: Double? = nil, gridImport: Double? = nil,
                gridExport: Double? = nil, autarkyPct: Double? = nil, costEur: Double? = nil) {
        self.end = end
        self.pv = pv
        self.consumption = consumption
        self.gridImport = gridImport
        self.gridExport = gridExport
        self.autarkyPct = autarkyPct
        self.costEur = costEur
    }

    /// nil = für heute gibt es noch keine Aufzeichnung.
    init?(_ s: EnergySummary) {
        guard s.hasData else { return nil }
        func total(_ k: String) -> Double? { s.totals[k] ?? nil }
        self.init(end: EMSTime.parse(s.end), pv: total("pv"), consumption: total("consumption"),
                  gridImport: total("grid_import"), gridExport: total("grid_export"),
                  autarkyPct: s.kpi["autarky_pct"]?.doubleValue, costEur: s.kpi["grid_cost_eur"]?.doubleValue)
    }

    public func isOver(at date: Date) -> Bool { end.map { date >= $0 } ?? false }
}

// MARK: - Abruf

public extension EmsApi {
    func widgetPrices() async throws -> WidgetPrices {
        func slots(_ list: [PriceSlot]) -> [WidgetPrices.Slot] {
            list.compactMap { s in
                guard let start = EMSTime.parse(s.start), let end = EMSTime.parse(s.end), end > start else { return nil }
                return WidgetPrices.Slot(start: start, end: end, ct: s.priceCtKwh)
            }
        }
        do {
            let p = try await get("/api/v1/prices?hours=24", as: PriceOverview.self)
            return WidgetPrices(current: p.current_price_ct_kwh, slots: slots(p.slots ?? []), dynamic: p.dynamic ?? false)
        } catch let e as ApiException where e.code == 404 {
            // älteres EMS: nur Octopus
            let t = try await get("/api/v1/octopus/tariff?hours=24", as: Tariff.self)
            return WidgetPrices(current: t.currentPriceCtKwh, slots: slots(t.slots), dynamic: t.timeOfUse)
        }
    }

    func widgetDay() async throws -> WidgetDay? {
        WidgetDay(try await get("/api/v1/energy/summary?period=day", as: EnergySummary.self))
    }
}

/// Ein Abruf je Datenart für alle Widgets: Mehrere Widgets, die iOS gleichzeitig auffrischt, teilen sich Anmeldung und Antwort.
public actor WidgetLoader {
    /// So junge Werte nicht noch einmal abfragen.
    private static let reuse: TimeInterval = 60

    private let storage: WatchStorage
    private let makeApi: @Sendable (WatchStorage) -> EmsApi
    private let now: @Sendable () -> Date
    private var api: EmsApi?
    private var running: [String: Task<Void, Never>] = [:]

    public init(storage: WatchStorage, now: @escaping @Sendable () -> Date = { Date() },
                makeApi: @escaping @Sendable (WatchStorage) -> EmsApi = { EmsApi.watch($0, timeout: 10) }) {
        self.storage = storage
        self.now = now
        self.makeApi = makeApi
    }

    public func snapshot() async -> WatchSnapshot {
        let old = storage.snapshot
        await load("snapshot", updatedAt: old.updatedAt, failed: old.error != nil) { api, now in
            try? JSONEncoder().encode(await api.watchSnapshot(old: old, now: now))
        }
        return storage.snapshot
    }

    public func prices() async -> WidgetState<WidgetPrices> { await state("prices") { try await $0.widgetPrices() } }

    public func day() async -> WidgetState<WidgetDay> { await state("day") { try await $0.widgetDay() } }

    private func state<V>(_ key: String, _ fetch: @escaping @Sendable (EmsApi) async throws -> V?) async -> WidgetState<V> {
        let old: WidgetState<V> = storage.widgetState(key)
        await load(key, updatedAt: old.updatedAt, failed: old.error != nil) { api, now in
            var new = old
            do {
                new.value = try await fetch(api)
                new.updatedAt = now()
                new.error = nil
            } catch {
                new.error = WatchData.errorText(error)
            }
            return try? JSONEncoder().encode(new)
        }
        return storage.widgetState(key)
    }

    private func load(_ key: String, updatedAt: Date?, failed: Bool,
                      _ fetch: @escaping @Sendable (EmsApi, @escaping @Sendable () -> Date) async -> Data?) async {
        if let task = running[key] { return await task.value }
        guard let login = storage.login else { return }
        if !failed, let updatedAt, abs(now().timeIntervalSince(updatedAt)) < Self.reuse { return }
        let api = session(login)
        let task = Task { [storage, now] in
            let data = await fetch(api, now)
            // Zwischendurch ab- oder neu angemeldet: Das Ergebnis gehört zur alten Sitzung.
            guard let data, storage.login == login else { return }
            storage.write(key, data)
        }
        running[key] = task
        await task.value
        running[key] = nil
    }

    /// Der Client hält den Access-Token im Speicher, deshalb für die ganze Sitzung behalten.
    private func session(_ login: WatchLogin) -> EmsApi {
        if let api, api.refreshToken == login.refreshToken, api.store.serverUrl == login.server { return api }
        let new = makeApi(storage)
        api = new
        return new
    }
}

public extension WatchStorage {
    func widgetState<V>(_ key: String) -> WidgetState<V> {
        guard login != nil else { return WidgetState(loggedIn: false) }
        return read(key).flatMap { try? JSONDecoder().decode(WidgetState<V>.self, from: $0) } ?? WidgetState()
    }

    /// Anmeldung der App für die Widgets übernehmen (nil = abgemeldet). true = hat sich geändert, Widgets neu laden.
    @discardableResult
    func mirror(_ new: WatchLogin?) -> Bool {
        guard new != login else { return false }
        if let new { return save(new) }
        write("login", nil)
        clearCache()
        return true
    }
}

// MARK: - Texte

public enum WidgetTexts {
    public static let login = "In der App anmelden"

    /// Wie WatchLines.status, mit dem Hinweis für das iPhone.
    public static func status(_ s: WatchSnapshot, now: Date, zone: TimeZone = .current) -> String {
        s.loggedIn ? WatchLines.status(s, now: now, zone: zone) : login
    }

    public static func status<V>(_ s: WidgetState<V>, now: Date, zone: TimeZone = .current) -> String {
        status(WatchSnapshot(updatedAt: s.updatedAt, error: s.error, loggedIn: s.loggedIn), now: now, zone: zone)
    }

    /// "Günstig ab 13:00 · 22,1 ct", nil = Preise schwanken nicht oder sind nicht bekannt.
    public static func cheapest(_ p: WidgetPrices, now: Date, zone: TimeZone = .current) -> String? {
        let hours = p.hours(from: now)
        guard let low = WidgetPrices.cheapest(hours) else { return nil }
        return (low == hours.first ? "Jetzt am günstigsten" : "Günstig ab \(EMSTime.clock(low.start, zone: zone))") + " · \(ct(low.ct))"
    }

    public static func ct(_ v: Double) -> String { Fmt.fixed(v, 1) + " ct" }

    /// Reihenfolge der Fahrzeuge: erst ladende, dann angesteckte.
    public static func order(_ list: [WatchVehicle]) -> [WatchVehicle] {
        list.filter(\.charging) + list.filter { !$0.charging && $0.connected } + list.filter { !$0.charging && !$0.connected }
    }
}
