import Foundation
import XCTest
@testable import EMSCore

final class WidgetTests: XCTestCase {
    private let utc = TimeZone(identifier: "UTC")!
    private let now = instant("2026-12-31T11:20:00Z")
    private let login = WatchLogin(server: "http://ems.local", username: "anna", role: "user", refreshToken: "r1")

    private func quarter(_ i: Int, _ ct: Double) -> WidgetPrices.Slot {
        let start = instant("2026-12-31T11:15:00Z").addingTimeInterval(Double(i) * 900)
        return .init(start: start, end: start.addingTimeInterval(900), ct: ct)
    }

    // MARK: Preise

    func testPriceFollowsSlotsWithoutNewFetch() {
        let p = WidgetPrices(current: 18, slots: [quarter(0, 30), quarter(1, 28)], dynamic: true)
        XCTAssertEqual(18, p.price(at: now, fetchedAt: now)) // Ladefenster: Preis beim Abruf zählt
        XCTAssertEqual(28, p.price(at: now.addingTimeInterval(900), fetchedAt: now))
        XCTAssertNil(p.price(at: now.addingTimeInterval(3600), fetchedAt: now))
        XCTAssertEqual(31, WidgetPrices(current: 31, slots: [], dynamic: false).price(at: now, fetchedAt: nil))
    }

    func testHoursAverageQuartersAndDropIncompleteTail() {
        // 11:15 bis 13:30: laufende Stunde teilweise bekannt, die letzte unvollständig
        let slots = [30, 30, 30, 20, 22, 24, 26, 10, 10].enumerated().map { quarter($0.offset, $0.element) }
        let hours = WidgetPrices(current: 30, slots: slots, dynamic: true).hours(from: now)
        XCTAssertEqual([30, 23], hours.map(\.ct))
        XCTAssertEqual(instant("2026-12-31T12:00:00Z"), hours[1].start)
        XCTAssertTrue(WidgetPrices(current: nil, slots: [], dynamic: true).hours(from: now).isEmpty)
    }

    func testCheapestText() {
        func text(_ ct: [Double]) -> String? {
            let slots = ct.enumerated().map { i, v in
                WidgetPrices.Slot(start: instant("2026-12-31T11:00:00Z").addingTimeInterval(Double(i) * 3600),
                                  end: instant("2026-12-31T12:00:00Z").addingTimeInterval(Double(i) * 3600), ct: v)
            }
            return WidgetTexts.cheapest(WidgetPrices(current: ct[0], slots: slots, dynamic: true), now: now, zone: utc)
        }
        XCTAssertEqual("Günstig ab 13:00 · 22,1 ct", text([30, 25, 22.1, 28]))
        XCTAssertEqual("Jetzt am günstigsten · 20,0 ct", text([20, 25]))
        XCTAssertNil(text([30, 30, 30]))
    }

    // MARK: Abruf

    private func server(_ replies: [String: String]) -> FakeTransport {
        let t = FakeTransport()
        t.on { replies[$0.url!.path].map { .init(status: 200, body: $0) } }
        t.on { $0.url!.path == "/api/v1/auth/refresh" ? .init(status: 200, body: #"{"access_token":"a","expires_in":1800,"role":"user"}"#) : nil }
        return t
    }

    private func loader(_ storage: WatchStorage, _ t: HTTPTransport, now: Date? = nil) -> WidgetLoader {
        let at = now ?? self.now
        return WidgetLoader(storage: storage, now: { at }) { EmsApi(store: WatchSessionStore($0), transport: t) }
    }

    private func storage() -> MemoryWatchStorage {
        let s = MemoryWatchStorage()
        XCTAssertTrue(s.mirror(login))
        return s
    }

    private func count(_ t: FakeTransport, _ path: String) -> Int { t.requests.filter { $0.url!.path == path }.count }

    func testPricesAndDay() async {
        let t = server([
            "/api/v1/prices": #"{"dynamic":true,"current_price_ct_kwh":26.7,"slots":[{"start":"2026-12-31T11:15:00+00:00","end":"2026-12-31T11:30:00+00:00","price_ct_kwh":26.7}]}"#,
            "/api/v1/energy/summary": #"{"has_data":true,"end":"2027-01-01T00:00:00+01:00","totals":{"pv":4.5,"consumption":9,"grid_import":5,"grid_export":null},"kpi":{"autarky_pct":44.4,"grid_cost_eur":1.4}}"#,
        ])
        let l = loader(storage(), t)
        let prices = await l.prices()
        XCTAssertEqual(WidgetPrices(current: 26.7, slots: [quarter(0, 26.7)], dynamic: true), prices.value)
        let day = await l.day()
        XCTAssertEqual(WidgetDay(end: instant("2026-12-31T23:00:00Z"), pv: 4.5, consumption: 9, gridImport: 5,
                                 autarkyPct: 44.4, costEur: 1.4), day.value)
        XCTAssertEqual(true, day.value?.isOver(at: instant("2026-12-31T23:00:00Z")))
        XCTAssertEqual("Stand 11:20", WidgetTexts.status(day, now: now, zone: utc))
        // Eine Anmeldung für beide, junge Werte werden wiederverwendet
        _ = await l.prices()
        XCTAssertEqual(1, count(t, "/api/v1/auth/refresh"))
        XCTAssertEqual(1, count(t, "/api/v1/prices"))
    }

    func testOlderEmsFallsBackToOctopus() async {
        let t = server(["/api/v1/octopus/tariff": #"{"time_of_use":false,"current_price_ct_kwh":31,"slots":[]}"#])
        t.on { $0.url!.path == "/api/v1/prices" ? .init(status: 404, body: "") : nil }
        let s = await loader(storage(), t).prices()
        XCTAssertEqual(WidgetPrices(current: 31, slots: [], dynamic: false), s.value)
    }

    func testErrorKeepsLastValueAndTime() async {
        let store = storage()
        let day = #"{"has_data":true,"totals":{"pv":4.5}}"#
        _ = await loader(store, server(["/api/v1/energy/summary": day])).day()
        let down = server([:])
        down.on { $0.url!.path == "/api/v1/energy/summary" ? .init(status: 502, body: "") : nil }
        let s = await loader(store, down, now: now.addingTimeInterval(900)).day()
        XCTAssertEqual(WidgetState(updatedAt: now, error: "EMS-Fehler 502", value: WidgetDay(pv: 4.5)), s)
    }

    func testWidgetsShareOneSnapshotRequest() async {
        let t = server(["/api/v1/energyflow/status": #"{"pv_production_w":3200}"#, "/api/v1/vehicles": "[]"])
        let l = loader(storage(), t)
        async let a = l.snapshot()
        async let b = l.snapshot()
        let both = await [a, b]
        XCTAssertEqual([3200, 3200], both.map { $0.energy?.pvW })
        XCTAssertEqual(1, count(t, "/api/v1/energyflow/status"))
    }

    func testRejectedLoginAsksToSignIn() async {
        let t = FakeTransport()
        t.on { _ in .init(status: 401, body: "") }
        let store = storage()
        let s = await loader(store, t).day()
        XCTAssertFalse(s.loggedIn)
        XCTAssertNil(store.login)
        XCTAssertEqual("In der App anmelden", WidgetTexts.status(s, now: now))
        let snapshot = await loader(store, t).snapshot()
        XCTAssertEqual("In der App anmelden", WidgetTexts.status(snapshot, now: now))
    }

    // MARK: Anmeldung der App

    func testMirrorClearsOldValues() {
        let s = storage()
        s.save(WatchSnapshot(energy: WatchEnergy(pvW: 1)))
        XCTAssertFalse(s.mirror(login))
        XCTAssertEqual(1, s.snapshot.energy?.pvW)
        var other = login
        other.refreshToken = "r2"
        XCTAssertTrue(s.mirror(other))
        XCTAssertNil(s.snapshot.energy)
        XCTAssertTrue(s.mirror(nil))
        XCTAssertFalse(s.snapshot.loggedIn)
        XCTAssertFalse(s.mirror(nil))
    }

    func testVehicleOrder() {
        let list = [WatchVehicle(id: "1", name: "a"), WatchVehicle(id: "2", name: "b", connected: true),
                    WatchVehicle(id: "3", name: "c", charging: true, connected: true)]
        XCTAssertEqual(["3", "2", "1"], WidgetTexts.order(list).map(\.id))
    }
}
