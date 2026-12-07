import XCTest
@testable import EMSCore

final class ChargeStateTests: XCTestCase {
    private func point(_ status: ChargePointStatus, mode: String = "manual", octopus: String? = nil) -> ChargePoint {
        ChargePoint(wallboxId: "wb1", name: "Garage", config: ChargePointConfig(mode: mode, octopusDeviceId: octopus), status: status)
    }

    func testOctopusWindowWithoutPowerIsNotCharging() {
        let p = point(ChargePointStatus(effectiveMode: "octopus", online: true, vehicleConnected: true, powerW: 0, released: true),
                      mode: "octopus", octopus: "car-1")
        let s = ChargeStates.of(p, ageS: 4, windowActive: true)
        XCTAssertEqual(.window, s.kind)
        XCTAssertEqual("Ladefenster aktiv", s.label)
    }

    func testPausedBeatsRegulationAndShowsWho() {
        let pause = ChargePause(by: "jan", until: "unplug", reason: "Pausiert von jan (bis zum Abstecken)")
        let p = point(ChargePointStatus(effectiveMode: "off", online: true, vehicleConnected: true, powerW: 0, released: false,
                                        limitedBy: "paused", paused: pause), mode: "octopus", octopus: "car-1")
        let s = ChargeStates.of(p, ageS: 4, windowActive: true)
        XCTAssertEqual(.paused, s.kind)
        XCTAssertEqual("Pausiert von jan (bis zum Abstecken)", s.detail)
        let still = ChargeStates.of(point(ChargePointStatus(online: true, powerW: 7000, paused: pause)), ageS: 4)
        XCTAssertEqual(.charging, still.kind)
        XCTAssertEqual("Lädt noch", still.label)
    }

    func testChargingOnlyWithMeasuredPower() {
        XCTAssertEqual(.charging, ChargeStates.of(point(ChargePointStatus(online: true, powerW: 7200)), ageS: 4).kind)
        XCTAssertEqual(.idle, ChargeStates.of(point(ChargePointStatus(online: true, powerW: 10)), ageS: 4).kind)
    }

    func testPvWaitsForSurplus() {
        let p = point(ChargePointStatus(effectiveMode: "pv", online: true, vehicleConnected: true, powerW: 0, limitedBy: "surplus"), mode: "pv")
        XCTAssertEqual("Wartet auf PV-Überschuss", ChargeStates.of(p, ageS: 4).label)
    }

    func testConcreteStates() {
        XCTAssertEqual("Wallbox nicht erreichbar", ChargeStates.of(point(ChargePointStatus(online: false)), ageS: 4).label)
        XCTAssertEqual("Kein Fahrzeug verbunden",
                       ChargeStates.of(point(ChargePointStatus(online: true, vehicleConnected: false, powerW: 0)), ageS: 4).label)
        let lm = LoadManagementStatus(active: true, devices: ["wb1": ["type": "wallbox", "allowed_amps": 0]])
        XCTAssertEqual("Durch §14a begrenzt", ChargeStates.of(point(ChargePointStatus(online: true, powerW: 0)), ageS: 4, lm: lm).label)
    }

    func testUnclearDataIsUnknownNotDerivedFromMode() {
        XCTAssertEqual(.unknown, ChargeStates.of(point(ChargePointStatus(), mode: "immediate"), ageS: 4).kind)
        XCTAssertEqual(.unknown, ChargeStates.of(point(ChargePointStatus(online: true, powerW: 7000)), ageS: 120).kind)
        XCTAssertEqual(.unknown, ChargeStates.of(point(ChargePointStatus(online: true, powerW: 0)), ageS: nil).kind)
        XCTAssertEqual(.unknown, ChargeStates.of(point(ChargePointStatus(online: true, vehicleConnected: true, powerW: nil)), ageS: 4).kind)
    }

    func testPendingUntilControllerTicks() {
        let p = point(ChargePointStatus(mode: "pv"), mode: "immediate")
        XCTAssertTrue(ChargeStates.pending(p, overviewUpdatedAt: "t1", savedAtTick: "t1", saved: true))
        let applied = point(ChargePointStatus(mode: "immediate"), mode: "immediate")
        XCTAssertTrue(ChargeStates.pending(applied, overviewUpdatedAt: "t1", savedAtTick: "t1", saved: true)) // noch kein neuer Durchlauf
        XCTAssertFalse(ChargeStates.pending(applied, overviewUpdatedAt: "t2", savedAtTick: "t1", saved: true))
        XCTAssertFalse(ChargeStates.pending(applied, overviewUpdatedAt: "t1", savedAtTick: nil, saved: false))
    }

    func testOctopusErrorIsNotNoWindow() throws {
        let now = instant("2026-11-30T22:00:00Z")
        guard case .error = OctopusWindows.of(nil, nil, now: now) else { return XCTFail() }
        XCTAssertEqual(.notConfigured, OctopusWindows.of(OctopusStatus(configured: false), nil, now: now))
        XCTAssertEqual(.error("HTTP 502"), OctopusWindows.of(OctopusStatus(configured: true, state: "error", lastError: "HTTP 502"), nil, now: now))
        let none = OctopusWindows.of(OctopusStatus(configured: true, state: "ok"), OctopusDevices(devices: [OctopusDevice(id: "car-1")]), now: now)
        XCTAssertNotNil(none.planValue)
        XCTAssertNil(none.planValue?.next)
        let devices = OctopusDevices(devices: [OctopusDevice(id: "car-1",
            planned: [DispatchWindow(start: "2026-11-30T21:30:00Z", end: "2026-11-30T23:30:00Z")])])
        let active = try XCTUnwrap(OctopusWindows.of(OctopusStatus(configured: true, state: "ok"), devices, now: now).planValue)
        XCTAssertTrue(active.active)
        XCTAssertEqual(["car-1"], active.activeDeviceIds)
    }

    func testTimeSlots() {
        let slots = Departures.timeSlots("04:00", "17:00", stepMin: 30)
        XCTAssertEqual(27, slots.count)
        XCTAssertEqual("04:00", slots.first)
        XCTAssertEqual("04:30", slots[1])
        XCTAssertEqual("17:00", slots.last)
        XCTAssertEqual(["03:00", "03:15", "03:30"], Departures.timeSlots("03:00:00", "03:30:00", stepMin: 15))
    }
}

/// Ladeansicht je Wallbox: Fahrzeugwechsel an einer go-e und Octopus-Fehlerfälle.
final class ChargeViewTests: XCTestCase {
    private let now = instant("2026-12-01T22:00:00Z")
    private let ok = OctopusStatus(configured: true, state: "ok")
    private func at(_ h: Double) -> String { EMSTime.isoUTC(now.addingTimeInterval(h * 3600)) }
    private func window(_ from: Double, _ to: Double) -> DispatchWindow { DispatchWindow(start: at(from), end: at(to), energyKwh: 5) }

    // Elroq hat ein laufendes Fenster, der Buzz keins
    private var devices: OctopusDevices {
        OctopusDevices(devices: [
            OctopusDevice(id: "oct-buzz", name: "ID. Buzz"),
            OctopusDevice(id: "oct-elroq", name: "Elroq", dispatchActive: true, planned: [window(-0.5, 2)]),
        ])
    }

    private func goe(_ status: ChargePointStatus, _ vehicle: ChargePointVehicle?, configured: String? = "oct-buzz") -> ChargePoint {
        ChargePoint(wallboxId: "goe", name: "Carport", vendor: "goe",
                    config: ChargePointConfig(mode: "octopus", octopusDeviceId: configured), status: status, vehicle: vehicle)
    }

    private func live(_ octopusId: String?, _ source: String?, powerW: Double = 0) -> ChargePointStatus {
        ChargePointStatus(online: true, vehicleConnected: true, powerW: powerW, octopusDeviceId: octopusId, octopusSource: source)
    }

    func testVehicleSwitchAssignsWindowToDetectedElroq() {
        let elroq = goe(live("oct-elroq", "vehicle"), ChargePointVehicle(supported: true, sessionId: "s2", vehicleId: "elroq",
                                                                          vehicleName: "Elroq", identifiedBy: "wallbox_card"))
        XCTAssertEqual("oct-elroq", ChargeView.effectiveOctopusId(elroq))
        let plan = ChargeView.plan(ChargeView.effectiveOctopusId(elroq), ok, devices, now: now)
        XCTAssertEqual(.active, plan.kind)
        XCTAssertEqual("Elroq", plan.device?.name)
        // aktives Fenster bei 0 W: "Ladefenster aktiv", keine Ladung
        let state = ChargeStates.of(elroq, ageS: 3, windowActive: plan.kind == .active)
        XCTAssertEqual(.window, state.kind)
        XCTAssertEqual("Ladefenster aktiv", state.label)
        XCTAssertEqual("Elroq", ChargeView.identity(elroq)?.label)

        // danach wieder der Buzz an derselben go-e: kein Fenster am Ladepunkt
        let buzz = goe(live("oct-buzz", "vehicle"), ChargePointVehicle(supported: true, sessionId: "s3", vehicleId: "buzz", vehicleName: "ID. Buzz"))
        XCTAssertEqual(.noWindow, ChargeView.plan(ChargeView.effectiveOctopusId(buzz), ok, devices, now: now).kind)
    }

    func testOlderEmsFallsBackToConfigButExplicitNoneShowsNoForeignWindow() {
        let old = goe(ChargePointStatus(online: true), nil, configured: "oct-elroq")
        XCTAssertEqual("oct-elroq", ChargeView.effectiveOctopusId(old))
        let none = goe(live(nil, "none"), nil, configured: "oct-elroq")
        XCTAssertNil(ChargeView.effectiveOctopusId(none))
        XCTAssertEqual(.noneAssigned, ChargeView.plan(nil, ok, devices, now: now).kind)
    }

    func testVehicleIdentityKinds() throws {
        let pending = goe(ChargePointStatus(online: true, vehicleConnected: false), ChargePointVehicle(
            supported: true, pending: PendingRelease(vehicleId: "elroq", vehicleName: "Elroq", expiresInS: 600)))
        let p = try XCTUnwrap(ChargeView.identity(pending))
        XCTAssertEqual(.pending, p.kind)
        XCTAssertEqual("Freigabe für Elroq wartet", p.label)
        XCTAssertTrue(p.canCancel)
        XCTAssertEqual(.unknown, ChargeView.identity(goe(ChargePointStatus(online: true), ChargePointVehicle(supported: true, sessionId: "s1")))?.kind)
        XCTAssertEqual(.noVehicle, ChargeView.identity(goe(ChargePointStatus(online: true, vehicleConnected: false), ChargePointVehicle(supported: true)))?.kind)
        XCTAssertNil(ChargeView.identity(goe(ChargePointStatus(), nil)))
    }

    func testOctopusFailureCasesAreDistinguishable() throws {
        func dev(_ d: OctopusDevice) -> OctopusDevices { OctopusDevices(devices: [d]) }
        let active = ChargeView.plan("e", ok, dev(OctopusDevice(id: "e", planned: [window(-1, 1)])), now: now)
        XCTAssertEqual("Ladefenster aktiv", active.label)

        let empty = ChargeView.plan("e", ok, dev(OctopusDevice(id: "e")), now: now)
        XCTAssertEqual(.noWindow, empty.kind)
        XCTAssertEqual("Kein Ladefenster geplant", empty.label)
        XCTAssertFalse(empty.stale)

        let broken = ChargeView.plan("e", ok, dev(OctopusDevice(id: "e", dispatchError: "KT-CT-4340")), now: now)
        XCTAssertEqual(.unknown, broken.kind)
        XCTAssertEqual("Ladeplanung derzeit unbekannt", broken.label)
        XCTAssertEqual("KT-CT-4340", broken.error)
        var limited = ok
        limited.state = "rate_limited"
        XCTAssertEqual(.unknown, ChargeView.plan("e", limited, dev(OctopusDevice(id: "e")), now: now).kind)
        var staleDevices = dev(OctopusDevice(id: "e"))
        staleDevices.dispatchesStale = true
        XCTAssertEqual(.unknown, ChargeView.plan("e", ok, staleDevices, now: now).kind)
        XCTAssertEqual(.unknown, ChargeView.plan("e", ok, nil, now: now).kind)

        let old = ChargeView.plan("e", ok, dev(OctopusDevice(id: "e", planned: [window(1, 3)], dispatchError: "timeout", dispatchStale: true)), now: now)
        XCTAssertEqual(.planned, old.kind)
        XCTAssertTrue(old.stale)
        XCTAssertNotNil(old.next)

        // Gesamtübersicht: gestörter leerer Abruf ist nicht "kein Fenster"
        let all = try XCTUnwrap(OctopusWindows.of(ok, dev(OctopusDevice(id: "e", dispatchError: "KT-CT-4340")), now: now).planValue)
        XCTAssertNil(all.next)
        XCTAssertEqual("KT-CT-4340", all.degraded)
        XCTAssertNil(OctopusWindows.of(ok, dev(OctopusDevice(id: "e")), now: now).planValue?.degraded)
    }

    func testChargingTagNeedsFreshMatchingTelemetry() {
        let charging = goe(live("oct-elroq", "vehicle", powerW: 7200), nil)
        XCTAssertEqual(7200, ChargeView.chargingPowerFor("oct-elroq", [charging], ageS: 3))
        XCTAssertNil(ChargeView.chargingPowerFor("oct-buzz", [charging], ageS: 3))
        XCTAssertNil(ChargeView.chargingPowerFor("oct-elroq", [charging], ageS: 120))
    }

    func testReleaseNeedsExplicitChoiceWithSeveralVehicles() {
        let buzz = Vehicle(id: "buzz", name: "ID. Buzz")
        let elroq = Vehicle(id: "elroq", name: "Elroq")
        XCTAssertNil(ChargeView.releaseChoice([buzz, elroq], nil))
        XCTAssertEqual("elroq", ChargeView.releaseChoice([buzz, elroq], "elroq")?.id)
        XCTAssertNil(ChargeView.releaseChoice([buzz, elroq], "geloescht"))
        XCTAssertEqual("buzz", ChargeView.releaseChoice([buzz], nil)?.id)
    }

    func testCancelFailuresKeepAMessage() {
        XCTAssertTrue(VehicleRelease.cancelFailed(404, "Keine wartende Freigabe").message.contains("schon gesetzt"))
        XCTAssertTrue(VehicleRelease.cancelFailed(404, "Not Found").message.contains("aktualisieren"))
        XCTAssertEqual("EMS nicht erreichbar", VehicleRelease.cancelFailed(0, "EMS nicht erreichbar").message)
    }
}

final class ChargeSummaryTests: XCTestCase {
    private let whenFmt: (String) -> String = { $0 }
    private let modes = [ChargeModeOption(id: "pv", label: "Nur PV"), ChargeModeOption(id: "octopus", label: "Stromanbieter steuert")]

    private func charging(_ p: ChargePoint) -> ChargeState { ChargeStates.of(p, ageS: 1) }

    /// Jans Fall 06.12.2026: Abfahrt wartet, Box lädt trotzdem 10,3 kW bei Soll 0 A.
    func testDepartureHoldWithIgnoredLockGivesOneSentenceAndWarning() {
        let note = "Wallbox lädt trotz Sperre mit 10.3 kW - sie setzt die Vorgabe des EMS nicht um. Wird erneut gesendet; Wallbox/OCPP-Verbindung prüfen."
        let p = ChargePoint(
            wallboxId: "cp", name: "Carport",
            config: ChargePointConfig(mode: "octopus"),
            status: ChargePointStatus(
                mode: "octopus", effectiveMode: "pv", online: true, vehicleConnected: true, powerW: 10300,
                phases: 3, targetAmps: 0, note: note,
                pv: PvStatus(measured: true, state: "waiting", reason: "Überschuss unter der Startschwelle",
                             actual: PvActual(carW: 10300, gridW: 10300, pvW: 0)),
                departure: DeparturePlan(vehicleName: "Elroq", departureAt: "Mo 04:00", targetSoc: 100,
                                         latestStart: "Mo 00:38", pvUntilSoc: 80, via: "octopus")),
            vehicle: ChargePointVehicle(supported: true, sessionId: "s1", vehicleId: "v1", vehicleName: "Elroq",
                                        identifiedBy: "app_tag", energyKwh: 4.4))
        let s = ChargeSummary.of(p, live: charging(p), plan: nil, modes: modes, fmtPower: wattFmt, fmtWhen: whenFmt)
        XCTAssertEqual("Elroq · 4,4 kWh geladen", s.vehicle)
        XCTAssertEqual("Abfahrt 100 % bis Mo 04:00: bis Mo 00:38 nur PV-Überschuss bis 80 %, danach plant der Stromanbieter.", s.why)
        XCTAssertEqual("Strom aus 10300 W Netz", s.source)
        XCTAssertEqual(note, s.warning)
    }

    func testPausedAndManualHaveNoFormula() {
        let base = ChargePoint(wallboxId: "cp", name: "Carport",
                               status: ChargePointStatus(mode: "pv", online: true, vehicleConnected: true, powerW: 0))
        var paused = base
        paused.status.paused = ChargePause(until: "manual")
        XCTAssertTrue(ChargeSummary.of(paused, live: charging(paused), plan: nil, modes: modes, fmtPower: wattFmt, fmtWhen: whenFmt)
            .why!.hasPrefix("Von Hand pausiert, bis Fortsetzen"))
        var manual = base
        manual.status.mode = "manual"
        XCTAssertEqual("Manuell: das EMS regelt diesen Ladepunkt nicht.",
                       ChargeSummary.of(manual, live: charging(manual), plan: nil, modes: modes, fmtPower: wattFmt, fmtWhen: whenFmt).why)
    }

    func testPvModeUsesHeadlineAndNoSourceWithoutMeasurement() {
        let p = ChargePoint(wallboxId: "cp", name: "Garage",
                            status: ChargePointStatus(mode: "pv", effectiveMode: "pv", online: true, vehicleConnected: true, powerW: 4000,
                                                      pv: PvStatus(measured: false, reason: "PV-Überschuss unbekannt: kein Netzzähler eingerichtet")))
        let s = ChargeSummary.of(p, live: charging(p), plan: nil, modes: modes, fmtPower: wattFmt, fmtWhen: whenFmt)
        XCTAssertEqual("Nur PV: PV-Überschuss unbekannt: kein Netzzähler eingerichtet", s.why)
        XCTAssertEqual(.warn, s.whyKind)
        XCTAssertNil(s.source)
        XCTAssertNil(s.warning)
        XCTAssertNil(s.vehicle)
    }

    func testEarlyDepartureExplainsWhyItChargesNow() {
        let p = ChargePoint(wallboxId: "cp", name: "Carport",
                            status: ChargePointStatus(mode: "octopus", online: true, vehicleConnected: true, powerW: 0,
                                                      departure: DeparturePlan(departureAt: "Mo 07:00", targetSoc: 100, phase: "charge",
                                                                               pvUntilSoc: 80, via: "octopus", early: true)))
        XCTAssertEqual("Abfahrt 100 % bis Mo 07:00: keine PV bis zum Spätstart erwartet, deshalb wird schon jetzt geladen (vorerst bis 80 %).",
                       ChargeSummary.of(p, live: charging(p), plan: nil, modes: modes, fmtPower: wattFmt, fmtWhen: whenFmt).why)
    }
}
