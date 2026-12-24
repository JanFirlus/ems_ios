import XCTest
@testable import EMSCore

final class Grid14aTests: XCTestCase {
    func testHeadlineDistinguishesTestFailsafeAndLimit() throws {
        XCTAssertNil(Grid14a.headline(false, "inactive", nil, false, "Shelly"))
        XCTAssertTrue(try XCTUnwrap(Grid14a.headline(true, "limited", 4200, true, "Shelly")).contains("TEST"))
        XCTAssertTrue(try XCTUnwrap(Grid14a.headline(true, "unknown", 4200, false, "Shelly")).contains("Failsafe"))
        let h = try XCTUnwrap(Grid14a.headline(true, "limited", 4200, false, "Kontakt am Shelly-Eingang"))
        XCTAssertTrue(h.contains("4,2 kW") && h.contains("Quelle: Kontakt am Shelly-Eingang"))
    }

    func testFieldsFollowTypeAndValueMode() {
        let contact = Grid14a.fields("shelly", nil, 4200).map(\.key)
        XCTAssertTrue(contact.contains("host") && contact.contains("invert") && contact.contains("limit_w"))
        XCTAssertFalse(contact.contains("value_mode"))
        let power = Grid14a.fields("mqtt", "power", 4200).map(\.key)
        XCTAssertTrue(power.contains("unit") && !power.contains("limit_w") && power.contains("failsafe_w"))
        XCTAssertTrue(Grid14a.fields("eebus", nil, 4200).isEmpty)
    }

    func testBodyConvertsTypes() {
        let body = Grid14a.body("modbus", ["host": "10.0.0.5", "port": "502", "address": "7", "register": "coil",
                                           "limit_w": "4200", "invert": "true", "grace_s": ""], 4200)
        XCTAssertEqual("modbus", body["type"])
        XCTAssertEqual(502, body["port"])
        XCTAssertEqual(4200, body["limit_w"])
        XCTAssertEqual(true, body["invert"])
        XCTAssertNil(body["grace_s"]) // leer -> Standard im EMS
    }

    func testPrefillOnlyForSameType() {
        let cfg: JSONObject = ["type": "shelly", "host": "1.2.3.4", "invert": true]
        XCTAssertEqual("1.2.3.4", Grid14a.prefill("shelly", cfg, 4200)["host"])
        XCTAssertEqual("true", Grid14a.prefill("shelly", cfg, 4200)["invert"])
        XCTAssertEqual("", Grid14a.prefill("http", cfg, 4200)["url"])
    }

    func testDecodesStatus() throws {
        let st = try decode(Grid14aStatus.self, """
            {"source":{"type":"shelly","label":"Kontakt am Shelly-Eingang: Shelly 1.2.3.4 Eingang 0","configured":true,"raw":null},
             "active":true,"signal_state":"limited","limit_w":4200,"test_active":true,
             "test":{"mode":"manual","limit_w":4200,"remaining_s":600,"by":"jan"},"minimum_w":4200,
             "types":[{"id":"none","label":"Keine Steuerbox"}],"can_edit":true,
             "events":[{"at":"2026-12-05T21:00:00+00:00","kind":"test","text":"gestartet"}]}
            """)
        XCTAssertTrue(st.testActive && st.canEdit)
        XCTAssertEqual("Test läuft: 4,2 kW, noch 10 min (gestartet von jan)", Grid14a.testLine(st.test))
    }
}

final class HeatPowerTests: XCTestCase {
    private let stored = obj("""
        {"room_target": {"type": "fixed", "value": 21.0}, "room_hysteresis_k": 0.3,
         "power": {"type": "device", "device_id": "em3", "key": "", "subtract": [{"device_id": "pm1", "key": ""}]}}
        """)

    func testParsesStoredSource() throws {
        let src = try XCTUnwrap(HeatPower.parse(stored))
        XCTAssertEqual(PowerTerm("em3"), src.main)
        XCTAssertEqual([PowerTerm("pm1")], src.subtract)
        XCTAssertNil(HeatPower.parse(nil))
        XCTAssertNil(HeatPower.parse(["power": ["type": "auto"]]))
        XCTAssertEqual("3EM − 1PM", HeatPower.label(src, ["em3": "3EM", "pm1": "1PM"]))
    }

    func testKeepsTemperatureSourcesWhenSaving() {
        let out = HeatPower.withPower(stored, PowerSource(PowerTerm("em3", "a_act_power"), [PowerTerm("pm1"), PowerTerm("pm1")]))
        XCTAssertEqual(stored["room_target"], out["room_target"])
        XCTAssertEqual(stored["room_hysteresis_k"], out["room_hysteresis_k"])
        XCTAssertEqual(PowerSource(PowerTerm("em3", "a_act_power"), [PowerTerm("pm1")]), HeatPower.parse(out))
        let cleared = HeatPower.withPower(stored, nil)
        XCTAssertNil(cleared["power"])
        XCTAssertEqual(stored["room_target"], cleared["room_target"])
        XCTAssertEqual(["heat_sources"], Array(HeatPower.patchBody(stored, nil).keys))
    }

    func testOptionsSkipOwnDeviceAndNonPowerFields() {
        let devices = [
            SourceDevice(deviceId: "wp", name: "WP", fields: ["power_w": 900]),
            SourceDevice(deviceId: "em3", name: "UV 3EM", fields: ["a_act_power": 2300, "a_voltage": 231, "total_act_power": 3000]),
        ]
        XCTAssertEqual(["UV 3EM · Gesamtleistung", "UV 3EM · a_act_power (2300)", "UV 3EM · total_act_power (3000)"],
                       HeatPower.options(devices, ownId: "wp").map(\.label))
    }

    func testDecodesOverviewWithDigitFields() throws {
        let o = try decode(HeatingOverview.self, """
            {"configured": true, "heatpumps": [{"device_id": "wp", "name": "WP", "value": 2500.0,
            "energy_today_kwh": 5.0, "energy_7d_kwh": 40.0, "heat_7d_kwh": 140.0, "work_factor_7d": 3.5,
            "power_source": {"value": 2500.0, "label": "3EM − 1PM", "parts": [{"device_id": "em3", "name": "3EM", "key": "", "sign": 1, "value": 3000.0}]},
            "demand": {"state": "heating", "label": "Heizbetrieb nötig", "room": {"actual": 20.1, "target": 21.0}}}],
            "water_heaters": [], "outdoor": [{"device_id": "t", "name": "Außen", "value": 1.5, "min_24h": -2.0, "max_24h": 4.0}]}
            """)
        let wp = o.heatpumps[0]
        XCTAssertEqual(40, wp.energy7dKwh)
        XCTAssertEqual(140, wp.heat7dKwh)
        XCTAssertEqual(3.5, wp.workFactor7d)
        XCTAssertEqual("3EM − 1PM", wp.powerSource?.label)
        XCTAssertEqual(21, wp.demand?.room?.target)
        XCTAssertEqual(-2, o.outdoor[0].min24h)
    }
}

final class HelpMarkdownTests: XCTestCase {
    func testBlocks() {
        let md = [
            "## Titel", "", "Zeile eins", "Zeile zwei", "",
            "- a", "- b", "  weiter", "", "1. x", "2. y", "",
            "| A | B |", "|---|---|", "| 1 | 2 |", "",
            "> **Hinweis:** Achtung", "",
            "```", "docker compose up -d", "```",
        ].joined(separator: "\n")
        let blocks = HelpMarkdown.parse(md)
        XCTAssertEqual(.heading(level: 2, text: "Titel"), blocks[0])
        XCTAssertEqual(.paragraph("Zeile eins Zeile zwei"), blocks[1])
        XCTAssertEqual(.list(ordered: false, items: ["a", "b weiter"]), blocks[2])
        XCTAssertEqual(.list(ordered: true, items: ["x", "y"]), blocks[3])
        XCTAssertEqual(.table(header: ["A", "B"], rows: [["1", "2"]]), blocks[4])
        XCTAssertEqual(.note([.paragraph("**Hinweis:** Achtung")]), blocks[5])
        XCTAssertEqual(.code("docker compose up -d"), blocks[6])
        XCTAssertEqual(7, blocks.count)
    }

    func testHardLineBreak() {
        XCTAssertEqual([.paragraph("**Firma**\nStraße 1\nOrt weiter")], HelpMarkdown.parse("**Firma**\\\nStraße 1\\\nOrt\nweiter\\"))
    }

    func testSpans() {
        let s = HelpMarkdown.spans("Ein **fetter**, *kursiver* `code` [Seite](help:lademodi) 3 * 4")
        XCTAssertEqual([.plain("Ein "), .bold("fetter"), .plain(", "), .italic("kursiver"), .plain(" "), .inlineCode("code"),
                        .plain(" "), .link(text: "Seite", target: "help:lademodi"), .plain(" 3 * 4")], s)
        XCTAssertEqual("lademodi", s[7].helpId)
    }

    func testHiddenAndForeignLinksBecomeText() {
        let s = HelpMarkdown.spans("[T](help:tibber) [W](https://x.de) [J](javascript:alert(1))", hidden: ["tibber"])
        XCTAssertEqual(.plain("T "), s[0])
        if case .link = s[1] {} else { XCTFail("Link erwartet") }
        XCTAssertFalse(s.contains { if case .link(_, let t) = $0 { return t.hasPrefix("javascript") } else { return false } })
    }

    func testParsesServerJson() throws {
        let page = try decode(HelpPage.self, #"{"id":"x","title":"X","section":"S","summary":"","contexts":[],"audience":"all","markdown":"Text","related":[{"id":"y","title":"Y"}],"hidden_links":["z"]}"#)
        XCTAssertEqual(["z"], page.hiddenLinks)
        let index = try decode(HelpIndex.self, #"{"sections":[{"title":"S","pages":[{"id":"x","title":"X","section":"S","summary":"","contexts":["charging"],"audience":"all"}]}],"contexts":{"charging":"x"}}"#)
        XCTAssertEqual("x", index.contexts["charging"])
    }
}

final class PriceControlTests: XCTestCase {
    // Ausschnitt einer echten Antwort von GET /api/v1/price-control
    private let body = """
        {"enabled": true, "dynamic": true, "price_source_label": "Octopus Heat",
         "methods": [
          {"id": "relay", "label": "Relais", "kind": "heat", "fields": [
            {"key": "cheap_hours", "label": "Günstigste Stunden", "type": "number", "unit": "h"}]},
          {"id": "sg_ready", "label": "SG-Ready", "kind": "heat", "fields": [
            {"key": "device_b", "label": "Relais an Kontakt 2", "type": "device", "methods": ["relay"], "required": true},
            {"key": "sg_cheap_state", "label": "In günstigen Zeiten", "type": "select", "default": "3",
             "options": [{"value": "3", "label": "Zustand 3"}, {"value": "4", "label": "Zustand 4"}]}]},
          {"id": "battery_charge", "label": "Speicher", "kind": "battery", "fields": [
            {"key": "target_soc", "label": "Ziel", "type": "number", "default": 80},
            {"key": "pv_aware", "label": "PV", "type": "bool", "default": true},
            {"key": "hold_cheap", "label": "nicht entladen", "type": "bool", "default": false, "modes": ["idle"]}]}],
         "devices": [
          {"device_id": "k1", "name": "Kontakt 1", "methods": ["relay", "sg_ready"]},
          {"device_id": "k2", "name": "Kontakt 2", "methods": ["relay", "sg_ready"]},
          {"device_id": "bat", "name": "SENEC", "methods": ["battery_charge"], "battery_modes": ["auto", "charge"]}],
         "rules": [{"device_id": "bat", "method": "battery_charge", "enabled": true, "target_soc": 90.5,
                    "decision": {"active": true, "state": "charge", "state_label": "lädt aus dem Netz",
                                 "reason": "günstiger Slot", "need_kwh": 6.0, "planned_kwh": 7.5,
                                 "windows": [{"start": "2026-12-05T01:00:00+00:00", "end": "2026-12-05T05:00:00+00:00"}]},
                    "applied": true, "error": null}]}
        """

    private var data: PriceControl { try! decode(PriceControl.self, body) }

    func testParsesMetaAndDecision() throws {
        XCTAssertEqual(3, data.methods.count)
        XCTAssertEqual(["auto", "charge"], data.devices.last?.batteryModes)
        let d = try XCTUnwrap(PriceControls.decision(data.rules[0]))
        XCTAssertTrue(d.active)
        XCTAssertEqual("lädt aus dem Netz", d.stateLabel)
        XCTAssertEqual(1, d.windows.count)
        XCTAssertEqual(7.5, d.plannedKwh!, accuracy: 0.001)
    }

    func testFieldsFollowBatteryModes() {
        let hold = data.methods.last!.fields.last!
        XCTAssertFalse(PriceControls.visible(hold, data.devices.last)) // SENEC: keine Entladesperre
        XCTAssertTrue(PriceControls.visible(hold, nil))
        XCTAssertTrue(PriceControls.visible(data.methods.last!.fields[0], data.devices.last))
    }

    func testTextAndParse() {
        let rule = data.rules[0]
        let target = data.methods.last!.fields[0]
        XCTAssertEqual("90,5", PriceControls.text(rule, target))
        XCTAssertEqual("80", PriceControls.text([:], target)) // Vorgabe
        XCTAssertEqual(.number(2.5), PriceControls.parse(target, "2,5"))
        XCTAssertEqual(.null, PriceControls.parse(target, " "))
        XCTAssertTrue(PriceControls.checked(rule, data.methods.last!.fields[1])) // Vorgabe true
    }

    func testNewRuleSkipsUsedDevicesAndPrefillsSgReady() throws {
        let sg = PriceControls.prefill(data, ["device_id": "k1", "method": "sg_ready"])
        XCTAssertEqual("k2", PriceControls.str(sg, "device_b")) // nicht Kontakt 1 selbst
        XCTAssertEqual("3", PriceControls.str(sg, "sg_cheap_state"))
        XCTAssertNil(PriceControls.newRule(data, data.rules + [sg])) // k1, k2 (Kontakt 2) und bat belegt
        let first = try XCTUnwrap(PriceControls.newRule(data, []))
        XCTAssertEqual("k1", PriceControls.str(first, "device_id"))
        XCTAssertEqual("relay", PriceControls.str(first, "method"))
    }

    func testSwitchingDeviceKeepsPossibleMethod() {
        let rule: JSONObject = ["device_id": "k1", "method": "sg_ready"]
        let moved = PriceControls.forDevice(data, data.devices.last!, rule)
        XCTAssertEqual("battery_charge", PriceControls.str(moved, "method"))
        let kept = PriceControls.forDevice(data, data.devices[1], rule)
        XCTAssertEqual("sg_ready", PriceControls.str(kept, "method"))
        XCTAssertEqual("k1", PriceControls.str(kept, "device_b"))
    }

    func testPutBodyDropsDisplayValues() {
        let body = PriceControls.putBody(data, data.rules)
        let rule = body["rules"]!.arrayValue![0].objectValue!
        XCTAssertEqual(["device_id", "method", "enabled", "target_soc"], Set(rule.keys))
    }

    func testSgContactsHideSecondRelay() throws {
        let wp = try decode(PriceControl.self, body.replacingOccurrences(
            of: "\"device_id\": \"k1\", \"name\": \"Kontakt 1\"",
            with: "\"device_id\": \"wp\", \"name\": \"WP\", \"sg_contacts\": true, \"price_note\": \"x\""))
        let dev = try XCTUnwrap(PriceControls.device(wp, "wp"))
        XCTAssertTrue(dev.sgContacts)
        var deviceB = wp.methods[1].fields[0]
        deviceB.hiddenIf = "sg_contacts"
        XCTAssertFalse(PriceControls.visible(deviceB, dev))
        XCTAssertTrue(PriceControls.visible(deviceB, PriceControls.device(wp, "k2")))
    }

    func testParsesPriceNote() throws {
        let d = try decode(PriceControl.self, body.replacingOccurrences(
            of: "\"enabled\": true, \"dynamic\": true",
            with: "\"enabled\": true, \"dynamic\": false, \"price_note\": \"Fester Preis\", \"price_now_ct_kwh\": 26.9"))
        XCTAssertEqual("Fester Preis", d.priceNote)
        XCTAssertEqual(26.9, d.priceNowCtKwh!, accuracy: 0.001)
    }

    func testDeviceContactsFieldsAndBody() throws {
        let info = try decode(DeviceContactsInfo.self, """
            {"supported": true, "relays": [{"value": "r1", "label": "Relais 1"}],
             "fields": [{"key": "sg_ready_1", "label": "SG 1", "type": "device"},
                        {"key": "lock_when", "label": "Sperre bei", "type": "select",
                         "options": [{"value": "on", "label": "an"}]},
                        {"key": "lock_via_sg", "label": "per SG", "type": "bool"}],
             "contacts": {"sg_ready_1": "r1"}}
            """)
        let sg1 = info.fields[0], lockWhen = info.fields[1], viaSg = info.fields[2]
        XCTAssertEqual(["", "r1"], DeviceContacts.options(sg1, info).map(\.value))
        XCTAssertEqual(["on"], DeviceContacts.options(lockWhen, info).map(\.value))
        XCTAssertFalse(DeviceContacts.visible(lockWhen, info.contacts))
        XCTAssertFalse(DeviceContacts.visible(viaSg, info.contacts))
        XCTAssertTrue(DeviceContacts.visible(viaSg, ["sg_ready_1": "r1", "sg_ready_2": "r2"]))
        XCTAssertTrue(DeviceContacts.visible(lockWhen, ["lock": "r3"]))
        XCTAssertEqual(.object(info.contacts), DeviceContacts.putBody(info.contacts)["contacts"])
    }
}

final class VehicleReleaseTests: XCTestCase {
    func testTagUidAsUppercaseHex() {
        XCTAssertEqual("04A22B1A", VehicleRelease.tagUidHex([0x04, 0xA2, 0x2B, 0x1A]))
        XCTAssertEqual("00FF", VehicleRelease.tagUidHex([0, 255]))
    }

    func testUnknownTagOffersLearning() {
        XCTAssertEqual(.unknownTag("DEAD"),
                       VehicleRelease.fromError(404, #"{"detail":{"message":"Unbekannter Tag","tag_uid":"DEAD"}}"#, fallback: "x"))
    }

    func testSeveralWallboxesAskForChoice() {
        let body = #"{"detail":{"message":"Mehrere","wallboxes":[{"id":"wb1","name":"Garage"},{"id":"wb2","name":"Carport"}]}}"#
        guard case .chooseWallbox(let options) = VehicleRelease.fromError(409, body, fallback: "x") else { return XCTFail() }
        XCTAssertEqual(["Garage", "Carport"], options.map(\.name))
    }

    func testDriverTagAsksForVehicle() {
        let body = #"{"detail":{"message":"Anna: bitte das Fahrzeug wählen","vehicles":[{"id":"buzz","name":"ID. Buzz"},{"id":"elroq","name":"Elroq"}],"driver_id":"d1","driver_name":"Anna"}}"#
        guard case .chooseVehicle(let driver, let options) = VehicleRelease.fromError(409, body, fallback: "x") else { return XCTFail() }
        XCTAssertEqual("Anna", driver)
        XCTAssertEqual(["buzz", "elroq"], options.map(\.id))
    }

    func testMessageNamesDriver() {
        var r = AuthorizeResult(result: "started", wallboxId: "wb", vehicleId: "v", vehicleName: "Elroq", driverName: "Anna")
        XCTAssertEqual("Laden für Elroq (Anna) freigegeben.", VehicleRelease.message(r))
        r.driverName = nil
        XCTAssertEqual("Laden für Elroq freigegeben.", VehicleRelease.message(r))
    }

    func testPlainErrorsAndOldEms() {
        XCTAssertEqual(.failed("Freigabe fehlgeschlagen: Timeout"),
                       VehicleRelease.fromError(502, #"{"detail":"Freigabe fehlgeschlagen: Timeout"}"#, fallback: "x"))
        guard case .failed(let old) = VehicleRelease.fromError(404, #"{"detail":"Not Found"}"#, fallback: "x") else { return XCTFail() }
        XCTAssertTrue(old.contains("aktualisieren"))
        XCTAssertEqual(.failed("Fahrzeug nicht gefunden"),
                       VehicleRelease.fromError(404, #"{"detail":"Fahrzeug nicht gefunden"}"#, fallback: "x"))
        guard case .failed(let none) = VehicleRelease.fromError(404, "", fallback: "x") else { return XCTFail() }
        XCTAssertTrue(none.contains("aktualisieren"))
    }

    func testReleaseMessage() {
        var r = AuthorizeResult(result: "pending", wallboxId: "wb1", vehicleId: "v1", vehicleName: "Buzz", expiresInS: 900)
        XCTAssertTrue(VehicleRelease.message(r).contains("angesteckt"))
        r.result = "started"
        XCTAssertTrue(VehicleRelease.message(r).hasPrefix("Laden für Buzz"))
        r.note = "Ladung ohne Karte läuft"
        XCTAssertEqual("Buzz: Ladung ohne Karte läuft", VehicleRelease.message(r))
        var waiting = PendingRelease(vehicleId: "v1", vehicleName: "Elroq", expiresInS: 840)
        XCTAssertEqual("Freigabe für Elroq wartet aufs Anstecken (noch 14 min)", VehicleRelease.pendingLine(waiting))
        waiting.connected = true
        XCTAssertTrue(VehicleRelease.pendingLine(waiting).contains("wird an der Wallbox gesetzt"))
    }

    func testWallboxChoiceShowsStateAndSuggestionFirst() {
        let body = #"{"detail":{"message":"Mehrere","wallboxes":[{"id":"wb1","name":"Garage","state":"free","plugged_for_s":null,"suggested":false},{"id":"wb2","name":"Carport","state":"unknown","plugged_for_s":11100,"vehicle_name":null,"suggested":true}]}}"#
        guard case .chooseWallbox(let o) = VehicleRelease.fromError(409, body, fallback: "x") else { return XCTFail() }
        XCTAssertEqual(["Carport", "Garage"], o.map(\.name))
        XCTAssertEqual("Auto steckt seit 3 h 5 min, Fahrzeug unbekannt", VehicleRelease.wallboxLine(o[0]))
        XCTAssertEqual("frei, kein Auto angesteckt", VehicleRelease.wallboxLine(o[1]))
        // ältere EMS ohne Zustand: keine Zeile
        XCTAssertNil(VehicleRelease.wallboxLine(VehicleRelease.WallboxOption(id: "wb", name: "Garage")))
    }

    func testConflictAsksToMove() {
        let body = #"{"detail":{"message":"Elroq ist schon an Carport zugeordnet (NFC-Tag in der App). Stattdessen an Garage freigeben?","conflict":{"wallbox_id":"wb2","wallbox_name":"Carport","movable":true}}}"#
        guard case .conflict(let message, let movable) = VehicleRelease.fromError(409, body, fallback: "x") else { return XCTFail() }
        XCTAssertTrue(movable)
        XCTAssertTrue(message.hasPrefix("Elroq ist schon an Carport"))
        guard case .conflict(_, let fixed) = VehicleRelease.fromError(409, body.replacingOccurrences(of: "true}", with: "false}"), fallback: "x")
        else { return XCTFail() }
        XCTAssertFalse(fixed)
    }

    func testMessageNamesWallbox() {
        let r = AuthorizeResult(result: "started", wallboxId: "wb", vehicleId: "v", vehicleName: "Elroq", wallboxName: "Garage")
        XCTAssertEqual("Laden für Elroq an Garage freigegeben.", VehicleRelease.message(r))
    }
}
