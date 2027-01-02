import XCTest
@testable import EMSCore

/// Zählerstand zum Jahreswechsel (ems-stack PR #232, nach v0.28.0).
final class YearEndTests: XCTestCase {
    private let overviewPath = "/api/v1/supplier/overview"
    private let billPath = "/api/v1/supplier/annual-bill"

    private func readings(_ list: String) throws -> YearEndReadings {
        try decode(YearEndReadings.self, #"{"date":"2026-12-31","readings":[\#(list)]}"#)
    }

    func testRows() throws {
        let card = try XCTUnwrap(YearEnd.card(readings("""
            {"label":"Bezug","source":"Lesekopf","read_at":"2026-12-31T23:05:00+00:00","value_kwh":1234567.8,"calculated":true,"approx":false,"missing_hours":0},
            {"label":"Bezug","source":"1EMH001","read_at":"2026-12-31T00:00:00","value_kwh":12345,"calculated":false,"approx":false,"missing_hours":0},
            {"label":"Einspeisung","source":"Lesekopf","read_at":"2027-01-02T10:00:00+00:00","value_kwh":987.6,"calculated":true,"approx":true,"missing_hours":2.25},
            {"label":"Einspeisung","source":"Zähler 2","read_at":"2027-01-03T10:00:00+00:00","value_kwh":null,"calculated":true,"approx":false,"missing_hours":30}
            """), startReadingAuto: false))
        XCTAssertEqual("Stand am 31.12.2026, 24:00 Uhr", card.title)
        XCTAssertNil(card.note)
        XCTAssertEqual([
            .init(label: "Bezug", value: "1.234.567,8 kWh", detail: "Lesekopf · berechnet aus dem Stand vom 01.01.2027"),
            .init(label: "Bezug", value: "12.345 kWh", detail: "1EMH001 · Ablesung vom 31.12.2026"),
            .init(label: "Einspeisung", value: "987,6 kWh", detail: "Lesekopf · ungefähr, berechnet aus dem Stand vom 02.01.2027"),
            .init(label: "Einspeisung", value: "nicht ermittelbar", detail: "Messwerte seit dem Jahreswechsel fehlen"),
        ], card.rows)
        XCTAssertNil(YearEnd.card(nil, startReadingAuto: true))
        XCTAssertNil(YearEnd.card(try readings(""), startReadingAuto: true))
    }

    private func load(overview: String?, bill: String? = nil) async throws -> (card: YearEnd.Card?, billCalls: Int) {
        let t = FakeTransport()
        t.on { r in
            switch r.url!.path {
            case "/api/v1/auth/refresh": return .init(status: 200, body: #"{"access_token":"a","expires_in":1800,"refresh_token":"r2"}"#)
            case self.overviewPath: return overview.map { .init(status: 200, body: $0) }
            case self.billPath: return bill.map { .init(status: 200, body: $0) }
            default: return nil
            }
        }
        let store = InMemorySessionStore()
        store.serverUrl = "https://ems.example.de"
        store.refreshToken = "r1"
        let card = try await EmsApi(store: store, transport: t).loadYearEnd()
        return (card, t.count(billPath))
    }

    private func overview(enabled: Bool) -> String {
        #"{"active":null,"annual_bill_enabled":\#(enabled),"year_end_readings":{"date":"2026-12-31","readings":[{"label":"Bezug","value_kwh":100}]}}"#
    }

    func testStartReadingNote() async throws {
        let auto = try await load(overview: overview(enabled: true), bill: #"{"consumption":{"start_reading_auto":true}}"#)
        XCTAssertNotNil(auto.card?.note)
        let own = try await load(overview: overview(enabled: true), bill: #"{"consumption":{"start_reading_auto":false}}"#)
        XCTAssertNotNil(own.card)
        XCTAssertNil(own.card?.note)
        let failed = try await load(overview: overview(enabled: true))
        XCTAssertNotNil(failed.card, "Zählerstand auch ohne Jahresabrechnung")
        XCTAssertNil(failed.card?.note)
        let off = try await load(overview: overview(enabled: false))
        XCTAssertNotNil(off.card)
        XCTAssertEqual(0, off.billCalls)
    }

    func testOlderEms() async throws {
        let without = try await load(overview: #"{"active":null,"annual_bill_enabled":true}"#)
        XCTAssertNil(without.card)
        XCTAssertEqual(0, without.billCalls)
        let unknown = try await load(overview: #"{"year_end_readings":null}"#)
        XCTAssertNil(unknown.card)
        let missing = try await load(overview: nil)
        XCTAssertNil(missing.card)
    }
}
