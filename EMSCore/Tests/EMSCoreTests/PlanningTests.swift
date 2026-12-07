import XCTest
@testable import EMSCore

final class DeparturesTests: XCTestCase {
    func testWeekdaysCompact() {
        XCTAssertEqual("Mo–Fr", Departures.weekdaysLabel([0, 1, 2, 3, 4]))
        XCTAssertEqual("Sa, So", Departures.weekdaysLabel([6, 5]))
        XCTAssertEqual("Mo, Mi–Fr", Departures.weekdaysLabel([0, 2, 3, 4]))
        XCTAssertEqual("täglich", Departures.weekdaysLabel(Array(0...6)))
        XCTAssertEqual("–", Departures.weekdaysLabel([]))
    }

    private func plan(phase: String = "hold", via: String = "octopus", soc: Double? = 40, cap: Bool = false,
                      gridNow: Bool = false, target: OctopusTargetOut? = nil) -> DeparturePlan {
        DeparturePlan(departureAt: "2026-12-07T06:00:00+00:00", targetSoc: 100, phase: phase, soc: soc, needKwh: 36, powerKw: 7.4,
                      latestStart: "2026-12-06T23:09:00+00:00", pvUntilSoc: 80, pvCapReached: cap, via: via, gridNow: gridNow,
                      octopusTarget: target)
    }

    func testHoldUntilLatestStartWithPvUpTo80() {
        let s = Departures.state(plan())
        XCTAssertEqual(.hold, s.kind)
        XCTAssertEqual("Wartet: 100 % bis Mo., 07.12. 07:00", s.label)
        XCTAssertEqual("Octopus aktiv ab Mo., 07.12. 00:09", s.details[0])
        XCTAssertEqual("bis dahin PV-Überschuss bis 80 %", s.details[1])
        XCTAssertEqual("SoC 40 % · Bedarf 36 kWh · 7,4 kW · über Octopus", s.details.last)
    }

    func testOtherPhases() {
        XCTAssertTrue(Departures.state(plan(cap: true)).details[1].hasPrefix("Akkuschonung"))
        XCTAssertEqual(.cheap, Departures.state(plan(via: "tariff", gridNow: true)).kind)
        let charge = Departures.state(plan(phase: "charge", target: OctopusTargetOut(soc: 100, time: "07:00")))
        XCTAssertTrue(charge.label.hasPrefix("Octopus lädt"))
        XCTAssertTrue(charge.details.contains("Octopus-Ziel 100 % bis 07:00"))
        XCTAssertTrue(Departures.state(plan(phase: "done")).label.hasPrefix("Ziel erreicht"))
        XCTAssertTrue(Departures.state(plan(soc: nil)).details.last!.hasPrefix("SoC unbekannt"))
    }

    func testEarlyOctopusWithoutPvExplainsWhy() {
        var p = plan(phase: "charge", target: OctopusTargetOut(soc: 80, time: "07:00"))
        p.early = true
        p.pvExpectedKwh = 0.4
        let s = Departures.state(p)
        XCTAssertTrue(s.label.hasPrefix("Octopus lädt"))
        XCTAssertEqual("kein Warten: bis zum Spätstart nur 0,4 kWh PV erwartet", s.details[0])
        XCTAssertEqual("vorerst bis 80 %, Rest ab Mo., 07.12. 00:09", s.details[1])
        XCTAssertTrue(s.details.contains("Octopus-Ziel 80 % bis 07:00"))
    }

    func testParsesServerJsonAndOverride() throws {
        let o = try decode(DeparturesOverview.self, """
            {"config":{"buffer_min":30,"safety_factor":1.5,"hold_mode":"off","care_soc":null,"efficiency":0.9,"care_window_h":2},
               "items":[{"id":"d1","vehicle_id":"v1","kind":"weekly","weekdays":[0,1],"time":"07:00","target_soc":90,
                 "enabled":true,"label":"Arbeit","next_at":"2026-12-07T06:00:00Z"}],
               "vehicles":[{"vehicle_id":"v1","vehicle_name":"Elroq","next_at":"2026-12-07T06:00:00Z","plan":null}]}
            """)
        XCTAssertNil(o.config.careSoc)
        XCTAssertEqual(80, try decode(DepartureConfig.self, "{}").careSoc) // fehlt = Standard, null = aus
        XCTAssertEqual("Mo, Di 07:00 · 90 % · Arbeit", Departures.itemText(o.items[0]))
        let dev = try decode(OctopusDevice.self, #"{"id":"car-1","target_override":[100.0,"07:00"]}"#)
        XCTAssertEqual("Abfahrtsziel aktiv: 100 % bis 07:00", Departures.overrideText(dev.targetOverride))
        XCTAssertNil(Departures.overrideText(nil))
    }

    func testOnceDepartureIsLocalIso() {
        XCTAssertEqual("2026-12-07T09:30", Departures.localIso(LocalDate(2026, 12, 7), LocalTime(9, 30)!))
        XCTAssertNil(Departures.parseTime("25:00"))
        XCTAssertEqual(LocalTime(7, 5), Departures.parseTime("7:05"))
        XCTAssertEqual("Mo., 07.12.2026", Departures.dayLabel(LocalDate(2026, 12, 7)))
    }
}

final class DeviceGroupsTests: XCTestCase {
    func testServerGroupWinsElseDerived() {
        XCTAssertEqual("other", DeviceGroups.of("switch", effective: "other"))
        XCTAssertEqual("controllable", DeviceGroups.of("wallbox"))
        XCTAssertEqual("battery", DeviceGroups.of("sensor", role: "battery_soc"))
        XCTAssertEqual("pv", DeviceGroups.of("sensor", role: "pv_production"))
        XCTAssertEqual("grid", DeviceGroups.of("sensor", role: "grid_net"))
        XCTAssertEqual("large", DeviceGroups.of("sensor", role: "heatpump_power"))
        XCTAssertEqual("other", DeviceGroups.of("sensor", role: "weather_temperature"))
        XCTAssertEqual("controllable", DeviceGroups.of("wallbox", effective: "unbekannt"))
    }

    private let tree = CircuitNode(
        id: "grid", name: "Netzanschluss", kind: "grid", isRoot: true,
        children: [
            CircuitNode(id: "eg", name: "EG", children: [CircuitNode(id: "k", name: "Küche", fuseAmps: 16, phases: 1, phase: "L2")]),
            CircuitNode(id: "og", name: "OG", fuseAmps: 25, maxUnbalanceA: 10, enforce: false),
        ])

    func testPathsAndFlattenFollowTree() {
        XCTAssertEqual(["eg": "EG", "k": "EG › Küche", "og": "OG"], DeviceGroups.circuitPaths(tree))
        XCTAssertEqual(["grid:0", "eg:1", "k:2", "og:1"], DeviceGroups.flatten(tree).map { "\($0.node.id):\($0.depth)" })
    }

    func testLimitTextAndPhases() {
        let k = tree.children[0].children[0]
        XCTAssertEqual("16 A 1-ph L2", DeviceGroups.limitText(k))
        XCTAssertEqual([1], DeviceGroups.usedPhases(k))
        XCTAssertEqual("25 A 3-ph · Schieflast ≤ 10 A · nur Überwachung", DeviceGroups.limitText(tree.children[1]))
    }

    func testCircuitLimitedChargePoint() {
        let p = ChargePoint(wallboxId: "wb", name: "Garage", status: ChargePointStatus(online: true, vehicleConnected: true, powerW: 0,
                                                                                      limitedBy: "circuit", limitedNode: "Garage L1"))
        XCTAssertEqual("Durch Stromkreis Garage L1 begrenzt", ChargeStates.of(p, ageS: 4).label)
    }
}

final class EnergyFlowsTests: XCTestCase {
    func testGridNet() {
        XCTAssertNil(EnergyFlows.gridNetW(EnergyFlow()))
        XCTAssertEqual(500, EnergyFlows.gridNetW(EnergyFlow(gridImportW: 500)))
        XCTAssertEqual(-300, EnergyFlows.gridNetW(EnergyFlow(gridImportW: 0, gridExportW: 300)))
    }

    func testLinksIgnoreNoiseAndFollowDirection() {
        let l = EnergyFlows.links(EnergyFlow(gridImportW: 0, gridExportW: 1200, pvProductionW: 20, batteryPowerW: -800))
        XCTAssertNil(l.pvToHouse) // unter Rauschschwelle
        XCTAssertNil(l.gridToHouse)
        XCTAssertEqual(1200, l.houseToGrid)
        XCTAssertNil(l.houseToBattery)
        XCTAssertEqual(800, l.batteryToHouse)

        let charging = EnergyFlows.links(EnergyFlow(gridImportW: 400, pvProductionW: 3000, batteryPowerW: 1500))
        XCTAssertEqual(3000, charging.pvToHouse)
        XCTAssertEqual(400, charging.gridToHouse)
        XCTAssertNil(charging.houseToGrid)
        XCTAssertEqual(1500, charging.houseToBattery)
        XCTAssertNil(charging.batteryToHouse)

        XCTAssertEqual(FlowLinks(), EnergyFlows.links(EnergyFlow()))
    }

    func testDescribeMatchesWebDashboard() {
        let none = EnergyFlows.describe(EnergyFlow(), wattFmt)
        XCTAssertEqual("Noch keine Live-Werte", none.title)
        XCTAssertFalse(EnergyFlows.hasValues(EnergyFlow()))

        let export = EnergyFlows.describe(EnergyFlow(gridExportW: 900, houseConsumptionW: 1600, pvProductionW: 2500), wattFmt)
        XCTAssertEqual(.good, export.tone)
        XCTAssertEqual("Überschuss: 900 W gehen ins Netz", export.title)
        XCTAssertEqual("PV erzeugt 2500 W · Verbrauch 1600 W", export.text)

        let mixed = EnergyFlows.describe(EnergyFlow(gridImportW: 500, houseConsumptionW: 2000, pvProductionW: 1500), wattFmt)
        XCTAssertEqual(.neutral, mixed.tone)
        XCTAssertEqual("75 % des Verbrauchs aus eigener Energie, 500 W aus dem Netz", mixed.title)

        let night = EnergyFlows.describe(EnergyFlow(gridImportW: 5000, houseConsumptionW: 5000, pvProductionW: 0, batterySocPercent: 12.4), wattFmt)
        XCTAssertEqual(.warn, night.tone)
        XCTAssertEqual("Das Haus bezieht 5000 W aus dem Netz", night.title)
        XCTAssertEqual("PV liefert gerade nichts · Akkustand 12 % · Verbrauch 5000 W", night.text)

        let selfSupply = EnergyFlows.describe(EnergyFlow(gridImportW: 10, houseConsumptionW: 700, batteryPowerW: -700), wattFmt)
        XCTAssertEqual(.good, selfSupply.tone)
        XCTAssertEqual("Das Haus versorgt sich gerade selbst", selfSupply.title)
        XCTAssertTrue(selfSupply.text.hasPrefix("Akku entlädt mit 700 W"))
    }
}

final class EnergySankeyTests: XCTestCase {
    private let flows = [
        EnergyFlowKwh(source: "pv", target: "home", kwh: 4),
        EnergyFlowKwh(source: "pv", target: "grid", kwh: 2),
        EnergyFlowKwh(source: "grid", target: "heatpump", kwh: 6),
        EnergyFlowKwh(source: "grid", target: "home", kwh: 3),
        EnergyFlowKwh(source: "battery", target: "loadpoint", kwh: 1),
    ]

    func testNoFlowsNoLayout() {
        XCTAssertNil(EnergySankey.layout([], height: 300))
        XCTAssertNil(EnergySankey.layout([EnergyFlowKwh(source: "pv", target: "home", kwh: 0)], height: 300))
    }

    func testNodesOrderedAndSummed() throws {
        let l = try XCTUnwrap(EnergySankey.layout(flows, height: 300))
        XCTAssertEqual(["pv", "battery", "grid"], l.left.map(\.key))
        XCTAssertEqual(["home", "heatpump", "loadpoint", "grid"], l.right.map(\.key))
        XCTAssertEqual(16, l.totalKwh, accuracy: 1e-9)
        XCTAssertEqual(9, l.left.first { $0.key == "grid" }!.kwh, accuracy: 1e-9)
        XCTAssertEqual(7, l.right.first { $0.key == "home" }!.kwh, accuracy: 1e-9)
        XCTAssertEqual("Einspeisung", l.right.last?.label)
    }

    func testLinksStackInsideNodes() throws {
        let l = try XCTUnwrap(EnergySankey.layout(flows, height: 300))
        for n in l.left {
            let own = l.links.filter { $0.source == n.key }
            XCTAssertEqual(n.y, own.first!.y0, accuracy: 0.01)
            XCTAssertEqual(n.y + n.h, own.last!.y0 + own.last!.h, accuracy: 0.5)
        }
        // alles passt in die Fläche
        for n in l.left + l.right { XCTAssertTrue(n.y >= 0 && n.y + n.h <= 300.01) }
    }

    func testUnknownTargetIsDrawnNotDropped() throws {
        let l = try XCTUnwrap(EnergySankey.layout([EnergyFlowKwh(source: "pv", target: "pool", kwh: 1)], height: 200))
        XCTAssertEqual(["pool"], l.right.map(\.label))
    }

    func testBreakdownAddsThirdColumnInSinkOrder() throws {
        let bd = [
            "heatpump": [EnergyDeviceKwh(id: "a", name: "Vitocal 16", kwh: 5), EnergyDeviceKwh(id: "b", name: "Brauchwasser-WP", kwh: 1)],
            "loadpoint": [EnergyDeviceKwh(id: "c", name: "Carport", kwh: 0.6),
                          EnergyDeviceKwh(id: EnergySankey.unassigned, name: "nicht zugeordnet", kwh: 0.4)],
        ]
        let l = try XCTUnwrap(EnergySankey.layout(flows, height: 400, breakdown: bd))
        XCTAssertEqual(["home", "heatpump:a", "heatpump:b", "loadpoint:c", "loadpoint:unassigned", "grid"], l.devices.map(\.key))
        XCTAssertEqual(["heatpump", "loadpoint"], l.split)
        XCTAssertTrue(l.devices.first { $0.key == "home" }!.pass)
        XCTAssertTrue(l.devices.first { $0.key == "loadpoint:unassigned" }!.unassigned)
        // Bänder aus einer Senke liegen lückenlos in ihr
        let hp = l.right.first { $0.key == "heatpump" }!
        let out = l.deviceLinks.filter { $0.parent == "heatpump" }
        XCTAssertEqual(hp.y, out.first!.y0, accuracy: 0.01)
        XCTAssertEqual(hp.y + hp.h, out.last!.y0 + out.last!.h, accuracy: 0.5)
        for d in l.devices { XCTAssertTrue(d.y >= 0 && d.y + d.h <= 400.01) }
        XCTAssertEqual(6, EnergySankey.maxColumn(flows, bd))
    }

    func testOnlyUnassignedShowsNoThirdColumn() throws {
        let bd = ["loadpoint": [EnergyDeviceKwh(id: EnergySankey.unassigned, name: "nicht zugeordnet", kwh: 1)]]
        XCTAssertTrue(try XCTUnwrap(EnergySankey.layout(flows, height: 300, breakdown: bd)).devices.isEmpty)
        XCTAssertEqual(4, EnergySankey.maxColumn(flows, bd))
    }

    func testLabelsDoNotOverlap() {
        let cy = EnergySankey.labelCenters([50, 55, 60, 290], height: 300, labelH: 36)
        for i in 1..<cy.count { XCTAssertGreaterThanOrEqual(cy[i] - cy[i - 1], 36 - 0.01) }
        XCTAssertLessThanOrEqual(cy.last!, 278)
    }

    func testConsumptionBySourceIgnoresExportAndBatteryCharge() {
        let by = EnergySankey.consumptionBySource(flows + [EnergyFlowKwh(source: "pv", target: "battery", kwh: 5)])
        XCTAssertEqual(4, by["pv"]!, accuracy: 1e-9)
        XCTAssertEqual(9, by["grid"]!, accuracy: 1e-9)
        XCTAssertEqual(1, by["battery"]!, accuracy: 1e-9)
    }

    func testPeriodNavigation() {
        let today = LocalDate(2026, 12, 6)
        XCTAssertEqual(LocalDate(2026, 11, 6), EnergySankey.shift(today, .month, -1))
        XCTAssertTrue(EnergySankey.isFuture(LocalDate(2027, 1, 1), .month, today: today))
        XCTAssertFalse(EnergySankey.isFuture(LocalDate(2026, 12, 31), .month, today: today))
        XCTAssertEqual("Heute", EnergySankey.title(today, .day, today: today))
        XCTAssertEqual("Gestern", EnergySankey.title(today.minusDays(1), .day, today: today))
        XCTAssertEqual("Do., 3. Dez. 2026", EnergySankey.title(LocalDate(2026, 12, 3), .day, today: today))
        XCTAssertEqual("Dezember 2026", EnergySankey.title(today, .month, today: today))
        XCTAssertEqual("2026", EnergySankey.title(today, .year, today: today))
    }

    func testCoverageShowsGaps() throws {
        let start = "2026-12-05T00:00:00+01:00"
        let end = "2026-12-06T00:00:00+01:00"
        let after = instant("2026-12-06T12:00:00Z")
        XCTAssertNil(EnergySankey.coverage(start, end, 96, now: after))
        let c = try XCTUnwrap(EnergySankey.coverage(start, end, 48, now: after))
        XCTAssertEqual(50, c.percent)
        XCTAssertEqual(12, c.missingHours, accuracy: 1e-9)
        // heute bis 06:10 lokal: 25 Viertelstunden möglich (inkl. laufender)
        let now = instant("2026-12-06T05:10:00Z")
        XCTAssertNil(EnergySankey.coverage("2026-12-06T00:00:00+01:00", "2026-12-07T00:00:00+01:00", 25, now: now))
        XCTAssertEqual(24, EnergySankey.coverage("2026-12-06T00:00:00+01:00", "2026-12-07T00:00:00+01:00", 6, now: now)?.percent)
        XCTAssertNil(EnergySankey.coverage(nil, end, 10, now: after))
    }
}

final class PlanPriorityExplainTests: XCTestCase {
    func testYieldingPointExplainsLeadAndReturn() {
        let pp = PointPlanPriority(rank: 2, count: 2, role: "yield", reason: "Vorrang hat Elroq (Ziel morgen 07:00).",
                                   targetAt: "2026-12-06T08:00:00+00:00", targetSource: "octopus", releaseInS: 61)
        let l = PlanPriorityExplain.line(pp) { _ in "Mo 09:00" }
        XCTAssertEqual("Weicht aus (2 von 2)", l.headline)
        XCTAssertEqual(.warn, l.kind)
        XCTAssertEqual("eigenes Ziel: Ladeziel beim Stromanbieter Mo 09:00", l.details[1])
        XCTAssertEqual("wieder genug Platz: zurück in 2 min", l.details[2])
    }

    func testSummaryNamesOrderAndYielding() {
        let p = PlanPriority(config: PlanPriorityConfig(enabled: true),
                             status: PlanPriorityStatus(enabled: true, order: ["wb2", "wb1"], yielding: ["wb1"]))
        let names = ["wb1": "Garage", "wb2": "Carport"]
        XCTAssertEqual(["Reihenfolge: Carport → Garage", "Weicht aus: Garage"], PlanPriorityExplain.summary(p) { names[$0] ?? $0 })
        XCTAssertEqual(["Aus: Ladepunkte teilen sich das Lastmanagement nach ihrer Priorität."],
                       PlanPriorityExplain.summary(PlanPriority()) { $0 })
    }

    func testParsesServerFieldsAndOlderEms() throws {
        let st = try decode(ChargePointStatus.self, #"{"limited_by":"priority","plan_priority":{"rank":1,"count":2,"role":"lead","reason":"x","target_at":null,"target_source":"immediate","lead_id":"wb1","release_in_s":null}}"#)
        XCTAssertEqual("lead", st.planPriority?.role)
        XCTAssertNil(try decode(ChargingOverview.self, #"{"points":[]}"#).planPriority)
    }
}

final class PvExplainTests: XCTestCase {
    func testUnknownSurplusIsShownAsUnknown() {
        let l = PvExplain.line(PvStatus(measured: false, reason: "PV-Überschuss unbekannt: kein Netzzähler eingerichtet"), wattFmt)
        XCTAssertEqual(.warn, l.kind)
        XCTAssertTrue(l.headline.contains("unbekannt"))
        XCTAssertTrue(l.details.isEmpty)
    }

    func testPartialPvShowsSplit() {
        let pv = PvStatus(sharePct: 50, thresholdW: 690, availableW: 900, measured: true, state: "charging",
                          reason: "Überschuss erreicht die Schwelle", targetW: 1380, pvW: 900, batteryW: 0, gridW: 480)
        let l = PvExplain.line(pv, wattFmt)
        XCTAssertEqual(.good, l.kind)
        XCTAssertEqual("verfügbar 900 W · Schwelle 690 W (50 % der Mindestleistung)", l.details[0])
        XCTAssertEqual("geplant: 900 W PV + 480 W Netz", l.details[1])
    }

    func testTimersAndBattery() {
        XCTAssertEqual("Start in 40 s", PvExplain.line(PvStatus(measured: true, state: "start_pending", startInS: 40), wattFmt).headline)
        let bridging = PvExplain.line(PvStatus(measured: true, state: "bridging", stopInS: 120, targetW: 1380,
                                               pvW: 0, batteryW: 1380, gridW: 0), wattFmt)
        XCTAssertEqual("Überbrückt, Stopp in 120 s", bridging.headline)
        XCTAssertEqual("geplant: 0 W PV + 1380 W Akku", bridging.details[1])
    }

    func testNewFieldsAreNotSentWhenUnknown() throws {
        let old = try encodeText(ChargePointConfig(mode: "pv"))
        XCTAssertFalse(old.contains("pv_min_share_pct"))
        XCTAssertTrue(old.contains(#""min_amps":6"#)) // Standardwerte werden gesendet
        let new = try encodeText(ChargePointConfig(mode: "pv", pvMinSharePct: 50, startDelayS: 0, stopDelayS: 120))
        XCTAssertTrue(new.contains(#""pv_min_share_pct":50"#) && new.contains(#""start_delay_s":0"#))
        XCTAssertTrue(PvExplain.showsShare("auto") && !PvExplain.showsShare("cheap") && PvExplain.showsDelays("cheap"))
    }

    func testMeasuredIsSeparateFromPlanAndUnknownSourceIsNamed() {
        let pv = PvStatus(measured: true, state: "charging", targetW: 1380, pvW: 900, batteryW: 0, gridW: 480,
                          actual: PvActual(carW: 1380, gridW: 480, batteryW: 0, pvW: 900))
        let l = PvExplain.line(pv, wattFmt)
        XCTAssertEqual("geplant: 900 W PV + 480 W Netz", l.details[1])
        XCTAssertEqual("gemessen: 1380 W Laden = 480 W Netz + 900 W PV", l.details[2])
        var stalePv = pv
        stalePv.sourceKnown = false
        stalePv.sourceNote = "Überschuss vorhanden, Quelle unbekannt"
        stalePv.actual = PvActual(carW: 1380, gridW: 200, unknownW: 1180)
        let stale = PvExplain.line(stalePv, wattFmt)
        XCTAssertEqual("geplant: 900 W Überschuss (Quelle unbekannt) + 480 W Netz", stale.details[1])
        XCTAssertEqual("gemessen: 1380 W Laden = 200 W Netz + 1180 W Quelle unbekannt", stale.details[2])
        XCTAssertEqual("Überschuss vorhanden, Quelle unbekannt", stale.details[3])
    }
}

final class SupplyExplainTests: XCTestCase {
    func testWallboxBeforeSenecShowsSource() throws {
        let supply = try decode(PointSupply.self, """
            {"scope":{"id":"grid","name":"Netzanschluss","raw_w":0.0,"basis":"grid_meter",
               "subtracted":[{"id":"senec","name":"SENEC","net_w":-2500.0}]},
               "batteries":[],"excluded_batteries":[{"id":"bat","name":"SENEC Akku","area":"SENEC"}],
               "summary":"Überschuss am Netzzähler, ohne SENEC; Speicher SENEC Akku zählt nicht"}
            """)
        XCTAssertTrue(SupplyExplain.restricted(supply))
        XCTAssertEqual("Quelle: Überschuss am Netzzähler, ohne SENEC; Speicher SENEC Akku zählt nicht", SupplyExplain.line(supply))
        XCTAssertEqual(-2500, supply.scope.subtracted.first?.netW)
    }

    func testPlainGridScopeSaysNothing() {
        let supply = PointSupply(summary: "Überschuss am Netzzähler")
        XCTAssertFalse(SupplyExplain.restricted(supply))
        XCTAssertNil(SupplyExplain.line(supply))
        XCTAssertNil(SupplyExplain.line(nil))
    }

    func testOwnAreaIsRestricted() {
        XCTAssertTrue(SupplyExplain.restricted(PointSupply(scope: SupplyScope(id: "senec", name: "SENEC"))))
        XCTAssertEqual("Eigener Bereich", SupplyExplain.boundaryLabel("isolated"))
        XCTAssertNil(SupplyExplain.boundaryLabel("none"))
    }
}
