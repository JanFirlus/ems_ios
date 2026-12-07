import XCTest
@testable import EMSCore

final class ChargingEditTests: XCTestCase {
    private func point(_ status: ChargePointStatus, mode: String = "pv") -> ChargePoint {
        ChargePoint(wallboxId: "wb1", name: "Garage", config: ChargePointConfig(mode: mode), status: status)
    }

    func testEffective() {
        XCTAssertNil(ChargeView.effective(point(ChargePointStatus(online: false))))
        XCTAssertEqual("EMS regelt nicht", ChargeView.effective(point(ChargePointStatus(targetAmps: 10), mode: "manual")))
        XCTAssertEqual("Automatik wartet auf Prognose · Soll 10 A (3-phasig)",
                       ChargeView.effective(point(ChargePointStatus(mode: "auto", phases: 3, targetAmps: 10))))
        XCTAssertEqual("Modus ruht während der Pause, danach regelt der Ladepunkt wieder so",
                       ChargeView.effective(point(ChargePointStatus(paused: ChargePause(until: "manual")))))
        XCTAssertNil(ChargeView.effective(point(ChargePointStatus())))
    }

    func testOctopusStateLabel() {
        XCTAssertNil(ChargeView.octopusStateLabel(nil))
        XCTAssertEqual("Boost lädt", ChargeView.octopusStateLabel("BOOSTING"))
        XCTAssertEqual("NEW_STATE", ChargeView.octopusStateLabel("NEW_STATE"))
    }

    func testPointPlanWithoutOctopus() {
        let p = ChargePoint(wallboxId: "wb1", name: "Garage", config: ChargePointConfig(octopusDeviceId: "d1"))
        XCTAssertNil(ChargeView.pointPlan(p, octopus: nil, octopusError: nil))
        let unknown = ChargeView.pointPlan(p, octopus: nil, octopusError: "offline")
        XCTAssertEqual(.unknown, unknown?.kind)
        XCTAssertEqual("offline", unknown?.error)
        XCTAssertNil(ChargeView.pointPlan(p, octopus: OctopusSnapshot(status: OctopusStatus(configured: false), devices: nil),
                                          octopusError: nil))
    }

    func testGridDraft() {
        var d = GridDraft(GridLimitConfig(enabled: true, mainFuseAmps: 35, phases: 3, marginW: 1000))
        XCTAssertFalse(d.changed)
        XCTAssertEqual(23_150, d.effectiveW)
        d.fuse = "5"
        XCTAssertFalse(d.valid)
        XCTAssertNil(d.body)
        d.fuse = "63"
        d.phases = 1
        XCTAssertTrue(d.changed)
        XCTAssertEqual(GridLimitConfig(enabled: true, mainFuseAmps: 63, phases: 1, marginW: 1000), d.body)
    }

    func testDepartureDraft() throws {
        let today = LocalDate(2026, 12, 7)
        var d = DepartureDraft(vehicleId: "car", today: today)
        XCTAssertEqual(LocalDate(2026, 12, 8), d.date)
        XCTAssertEqual(#"{"enabled":true,"kind":"weekly","target_soc":80,"time":"07:00","vehicle_id":"car","weekdays":[0,1,2,3,4]}"#,
                       try encodeText(d.body))
        d.kind = "once"
        d.time = "06:30"
        d.label = "  Urlaub "
        XCTAssertEqual(#"{"at":"2026-12-08T06:30","enabled":true,"kind":"once","label":"Urlaub","target_soc":80,"vehicle_id":"car"}"#,
                       try encodeText(d.body))
        d.kind = "weekly"
        d.weekdays = []
        XCTAssertFalse(d.valid)

        let once = try decode(Departure.self, #"{"id":"x","vehicle_id":"car","kind":"once","at":"2026-12-09T05:15:00Z","target_soc":70}"#)
        let back = DepartureDraft.of(once, today: today)
        XCTAssertEqual("06:15", back.time) // Berlin, Winterzeit
        XCTAssertEqual(LocalDate(2026, 12, 9), back.date)
        XCTAssertEqual([0, 1, 2, 3, 4], back.weekdays)
    }

    func testDepartureConfigDraft() throws {
        var d = DepartureConfigDraft(DepartureConfig(bufferMin: 30, safetyFactor: 1.2, holdMode: "pv", careSoc: nil,
                                                     efficiency: 0.9, careWindowH: 2))
        XCTAssertEqual("1,2", d.factor)
        XCTAssertEqual("", d.care)
        XCTAssertEqual(.null, d.body?["care_soc"])
        d.care = "40"
        XCTAssertFalse(d.valid)
        d.care = "85"
        XCTAssertEqual(.number(85), d.body?["care_soc"])
        d.factor = "3,5"
        XCTAssertNil(d.body)
    }
}
