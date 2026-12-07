import XCTest
@testable import EMSCore

final class ServerUrlTests: XCTestCase {
    func testAddsSchemeAndStripsSlash() {
        XCTAssertEqual("http://192.168.1.20:8090", EmsApi.normalizeServerUrl(" 192.168.1.20:8090/ "))
    }

    func testKeepsReverseProxyPrefix() {
        XCTAssertEqual("https://ems.example.de/ems", EmsApi.normalizeServerUrl("https://ems.example.de/ems/"))
    }

    func testStripsApiPath() {
        XCTAssertEqual("https://ems.example.de", EmsApi.normalizeServerUrl("https://ems.example.de/api/v1"))
    }

    func testRejectsGarbage() {
        XCTAssertNil(EmsApi.normalizeServerUrl(""))
        XCTAssertNil(EmsApi.normalizeServerUrl("http://"))
    }

    func testWarnsOnlyForPublicHttp() {
        XCTAssertFalse(EmsApi.isInsecurePublic("http://192.168.1.20:8090"))
        XCTAssertFalse(EmsApi.isInsecurePublic("http://emspi.fritz.box:8090"))
        XCTAssertFalse(EmsApi.isInsecurePublic("http://100.101.1.2:8090"))
        XCTAssertFalse(EmsApi.isInsecurePublic("https://ems.example.de"))
        XCTAssertTrue(EmsApi.isInsecurePublic("http://ems.example.de"))
    }
}

final class OtpRequiredTests: XCTestCase {
    func testDetectsOtpRequiredBody() {
        XCTAssertTrue(EmsApi.isOtpRequired(#"{"detail":"Bestätigungscode eingeben","otp_required":true}"#))
    }

    func testPlainWrongPasswordIsNotOtp() {
        XCTAssertFalse(EmsApi.isOtpRequired(#"{"detail":"Benutzername oder Passwort falsch"}"#))
        XCTAssertFalse(EmsApi.isOtpRequired(#"{"otp_required":false}"#))
        XCTAssertFalse(EmsApi.isOtpRequired(nil))
        XCTAssertFalse(EmsApi.isOtpRequired("kein json"))
    }
}

final class DemoTests: XCTestCase {
    func testNoUrlMeansNoDemo() {
        XCTAssertNil(Demo.access("", "demo", "demo"))
        XCTAssertNil(Demo.access("   ", "demo", "demo"))
    }

    func testUrlIsNormalized() throws {
        let access = try XCTUnwrap(Demo.access("https://demo.example.de/", " demo ", "pw"))
        XCTAssertEqual("https://demo.example.de", access.url)
        XCTAssertEqual("demo", access.username)
    }

    func testMissingLoginMeansNoDemo() {
        XCTAssertNil(Demo.access("https://demo.example.de", "", "pw"))
        XCTAssertNil(Demo.access("https://demo.example.de", "demo", ""))
    }

    func testParsesServerInfo() throws {
        let info = try decode(DemoInfo.self, #"{"demo":true,"message":"x","reset_hours":6,"next_reset":"2026-12-07T12:00:00+01:00"}"#)
        XCTAssertTrue(info.demo)
        XCTAssertEqual(6, info.resetHours)
        XCTAssertFalse(try decode(DemoInfo.self, #"{"demo":false}"#).demo)
    }
}

final class BillingTests: XCTestCase {
    func testMonthLabels() {
        XCTAssertEqual("Dezember 2026", Billing.monthLabel("2026-12"))
        XCTAssertEqual("März 2027", Billing.monthLabel("2027-03"))
        XCTAssertEqual("kaputt", Billing.monthLabel("kaputt"))
        XCTAssertEqual("2026-01", Billing.currentMonth(LocalDate(2026, 1, 15)))
    }

    func testQueryWithAndWithoutRate() {
        XCTAssertEqual("month=2026-12&group_by=driver", Billing.query("2026-12", "driver", nil))
        XCTAssertEqual("month=2026-12&group_by=cost_center&rate_ct=30.50", Billing.query("2026-12", "cost_center", 30.5))
    }

    func testParseRate() {
        XCTAssertEqual(30.0, Billing.parseRate("30"))
        XCTAssertEqual(30.5, Billing.parseRate(" 30,5 "))
        XCTAssertNil(Billing.parseRate(""))
        XCTAssertNil(Billing.parseRate("abc"))
        XCTAssertNil(Billing.parseRate("900"))
    }

    func testFormatting() {
        XCTAssertEqual("12,3 kWh", Billing.kwh(12.34))
        XCTAssertEqual("–", Billing.kwh(nil))
        XCTAssertEqual("≈ 3,21 €", Billing.eur(3.211, estimated: true))
        XCTAssertEqual("–", Billing.eur(nil))
        XCTAssertEqual("43 %", Billing.percent(0.425))
        XCTAssertEqual("ladeabrechnung-2026-12.pdf", Billing.fileName("2026-12", "pdf"))
    }
}

final class ChargeModesTests: XCTestCase {
    private let modes = [
        ChargeModeOption(id: "pv", label: "Nur PV"),
        ChargeModeOption(id: "octopus", label: "Stromanbieter steuert", needsOctopus: true, available: false,
                         unavailableReason: "Kein Stromanbieter eingerichtet"),
        ChargeModeOption(id: "cheap", label: "Günstig laden (Tibber)", provider: "Tibber", hint: "Günstigste Stunden"),
    ]

    func testHidesUnavailableUnlessInUse() {
        XCTAssertEqual(["pv", "cheap"], ChargeModes.selectable(modes, "pv").map(\.id))
        XCTAssertEqual(["pv", "octopus", "cheap"], ChargeModes.selectable(modes, "pv", "octopus").map(\.id))
        XCTAssertEqual("Stromanbieter steuert – nicht verfügbar", ChargeModes.optionLabel(modes[1]))
    }

    func testHintAndEffectiveLabel() {
        XCTAssertEqual("Kein Stromanbieter eingerichtet", ChargeModes.hint(modes, "octopus"))
        XCTAssertEqual("Günstigste Stunden", ChargeModes.hint(modes, "cheap"))
        XCTAssertEqual("Günstig laden (Tibber)", ChargeModes.effectiveLabel(modes, "cheap"))
        XCTAssertEqual("Stromanbieter steuert", ChargeModes.effectiveLabel(modes, "octopus"))
    }
}

final class FeatureFlagsTests: XCTestCase {
    private let features = Features(
        features: [Feature(id: "assistant", enabled: false), Feature(id: "octopus", enabled: true)],
        active: ["octopus"])

    func testUnknownStateShowsEverything() {
        XCTAssertTrue(FeatureFlags.isOn(nil, FeatureFlags.assistant))
        XCTAssertTrue(FeatureFlags.isOn(features, nil))
    }

    func testFollowsActiveList() {
        XCTAssertFalse(FeatureFlags.isOn(features, FeatureFlags.assistant))
        XCTAssertTrue(FeatureFlags.isOn(features, "octopus"))
    }

    func testToggleRules() {
        let free = Feature(id: "tibber")
        XCTAssertEqual("tibber", free.label) // label = id
        XCTAssertTrue(FeatureFlags.canToggle(free, role: "admin"))
        XCTAssertTrue(FeatureFlags.canToggle(free, role: "installer"))
        XCTAssertFalse(FeatureFlags.canToggle(free, role: "user"))
        XCTAssertFalse(FeatureFlags.canToggle(Feature(id: "tibber", allowed: false), role: "admin"))
        // nicht mehr freigegeben, aber noch an: ausschalten geht
        XCTAssertTrue(FeatureFlags.canToggle(Feature(id: "tibber", allowed: false, enabled: true), role: "admin"))
        // EEBUS während einer Begrenzung
        XCTAssertFalse(FeatureFlags.canToggle(Feature(id: "eebus", enabled: true, lockedReason: "Begrenzung aktiv"), role: "admin"))
    }

    func testParsesServerJson() throws {
        let raw = """
            {"features":[{"id":"octopus","label":"Octopus Energy","group":"integration","description":"x",
            "allowed":true,"licensed":true,"enabled":true,"restart_required":false,"locked_reason":null}],
            "active":["octopus"],"modules":[{"id":"mqtt","enabled":false}]}
            """
        let parsed = try decode(Features.self, raw)
        XCTAssertTrue(parsed.features.first!.enabled)
        XCTAssertTrue(FeatureFlags.isOn(parsed, "octopus"))
        // fehlendes label fällt auf id zurück
        XCTAssertEqual("x", try decode(Feature.self, #"{"id":"x"}"#).label)
    }
}

final class FreshnessTests: XCTestCase {
    private let zone = TimeZone(identifier: "Europe/Berlin")!
    private let received = instant("2026-11-30T17:42:10Z") // 18:42:10 Ortszeit

    func testPhases() {
        XCTAssertEqual(.loading, Freshness.of(hasData: false, error: nil, receivedAt: nil).phase)
        XCTAssertEqual(.failed, Freshness.of(hasData: false, error: "timeout", receivedAt: nil).phase)
        XCTAssertEqual(.connectionLost, Freshness.of(hasData: true, error: "timeout", receivedAt: received, ageS: 2, now: received).phase)
        XCTAssertEqual(.fresh, Freshness.of(hasData: true, error: nil, receivedAt: received, ageS: 2, now: received).phase)
    }

    func testSuccessfulFetchCanStillBeStale() {
        XCTAssertEqual(.stale, Freshness.of(hasData: true, error: nil, receivedAt: received, ageS: 2, backendStale: true, now: received).phase)
        XCTAssertEqual(.stale, Freshness.of(hasData: true, error: nil, receivedAt: received, ageS: 2, staleSources: ["PV"], now: received).phase)
        XCTAssertEqual(.stale, Freshness.of(hasData: true, error: nil, receivedAt: received, ageS: 45, now: received).phase)
        // Alter läuft weiter, auch ohne neuen Abruf
        XCTAssertEqual(.stale, Freshness.of(hasData: true, error: nil, receivedAt: received, ageS: 2,
                                            now: received.addingTimeInterval(60)).phase)
    }

    func testLabels() {
        let lost = Freshness.of(hasData: true, error: "timeout", receivedAt: received, ageS: 10, now: received)
        XCTAssertEqual("Verbindung unterbrochen · Messwerte von 18:42", lost.label(zone: zone, now: received))
        let lostNoAge = Freshness.of(hasData: true, error: "timeout", receivedAt: received, ageS: nil, now: received)
        XCTAssertEqual("Verbindung unterbrochen · Zuletzt abgerufen 18:42", lostNoAge.label(zone: zone, now: received))
        let fresh = Freshness.of(hasData: true, error: nil, receivedAt: received, ageS: 0, now: received)
        XCTAssertNil(fresh.label(zone: zone, now: received))
        XCTAssertEqual("Messwerte von 18:42:10", fresh.label(zone: zone, now: received, showFresh: true))
        let stale = Freshness.of(hasData: true, error: nil, receivedAt: received, ageS: 2, staleSources: ["PV", "Netz"], now: received)
        XCTAssertEqual("Messwerte veraltet · Stand 18:42 · PV, Netz", stale.label(zone: zone, now: received))
    }

    func testLatestStartedFetchWins() {
        let order = LatestWins()
        let poll = order.begin()
        let manual = order.begin()
        XCTAssertTrue(order.accept(manual))
        XCTAssertFalse(order.accept(poll)) // ältere, langsamere Antwort verworfen
        let poll2 = order.begin()
        order.override() // Antwort auf Speichern
        XCTAssertFalse(order.accept(poll2))
    }
}

final class FormatAndTimeTests: XCTestCase {
    func testJavaLikeRounding() {
        XCTAssertEqual("0,3", Fmt.fixed(0.25, 1)) // HALF_UP wie Java, nicht Banker's
        XCTAssertEqual("4,2", Fmt.fixed(4.2, 1))
        XCTAssertEqual("10,30", Fmt.fixed(10.3, 2))
        XCTAssertEqual(43, Fmt.roundInt(42.5))
    }

    func testIsoParsing() {
        XCTAssertEqual(instant("2026-12-07T06:00:00Z"), EMSTime.parse("2026-12-07T07:00:00+01:00"))
        XCTAssertEqual(instant("2026-12-07T06:00:00Z"), EMSTime.parse("2026-12-07T06:00:00")) // ohne Zone = UTC
        assertSameTime(instant("2026-12-07T06:00:00Z").addingTimeInterval(0.123456),
                       EMSTime.parse("2026-12-07T06:00:00.123456+00:00")!)
        XCTAssertEqual(instant("2026-12-07T06:00:00Z"), EMSTime.parse("2026-12-07T06:00Z"))
        XCTAssertNil(EMSTime.parse("2026-02-31T06:00:00Z"))
        XCTAssertNil(EMSTime.parse("Mo 04:00"))
        XCTAssertEqual("2026-12-07T06:00:00Z", EMSTime.isoUTC(instant("2026-12-07T07:00:00+01:00")))
    }

    func testLocalDate() {
        XCTAssertEqual(LocalDate(2026, 2, 28), LocalDate(2026, 1, 31).plusMonths(1))
        XCTAssertEqual(LocalDate(2027, 1, 1), LocalDate(2026, 12, 31).plusDays(1))
        XCTAssertEqual(0, LocalDate(2026, 12, 7).weekdayIndex) // Montag
        XCTAssertEqual("2026-12-07", LocalDate(2026, 12, 7).description)
    }

    func testJsonValueRoundTrip() throws {
        let v = JSONValue.parse(#"{"a":[1,2.5,"x",true,null],"b":{"c":502}}"#)!
        XCTAssertEqual(2.5, v["a"]?.arrayValue?[1].doubleValue)
        XCTAssertEqual("502", v["b"]?["c"]?.stringValue)
        XCTAssertEqual(#"{"a":[1,2.5,"x",true,null],"b":{"c":502}}"#, v.jsonText)
    }
}

extension XCTestCase {
    func assertSameTime(_ a: Date, _ b: Date, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertLessThan(abs(a.timeIntervalSince(b)), 0.000_01, file: file, line: line)
    }
}

final class DisplayTests: XCTestCase {
    private let berlin = TimeZone(identifier: "Europe/Berlin")!

    func testPowerAndUnits() {
        XCTAssertEqual("–", Fmt.power(nil))
        XCTAssertEqual("850 W", Fmt.power(850))
        XCTAssertEqual("1,25 kW", Fmt.power(1250))
        XCTAssertEqual("-2,50 kW", Fmt.power(-2500))
        XCTAssertEqual("12,3 kWh", Fmt.kwh(12.34))
        XCTAssertEqual("76 %", Fmt.percent(75.6))
        XCTAssertEqual("28,4 ct/kWh", Fmt.ct(28.43))
        XCTAssertEqual("3,50 €", Fmt.eur(3.5))
        XCTAssertEqual("12,0 h", Fmt.hours(12))
        XCTAssertEqual("3 Tage", Fmt.hours(72))
    }

    func testTimes() {
        XCTAssertEqual("07:00", Fmt.time("2026-12-07T06:00:00Z", zone: berlin))
        XCTAssertEqual("Mo. 07.12. 07:00", Fmt.dateTime("2026-12-07T06:00:00", zone: berlin))
        XCTAssertEqual("Mo. 07.12. 01:00 – 05:00", Fmt.window("2026-12-07T00:00:00Z", "2026-12-07T04:00:00Z", zone: berlin))
        XCTAssertEqual("–", Fmt.time(nil))
    }

    func testTelemetryAge() {
        let received = instant("2026-12-07T10:00:10Z")
        XCTAssertEqual(4, ChargeStates.telemetryAgeS(ChargingOverview(ageS: 4), receivedAt: received))
        XCTAssertEqual(10, ChargeStates.telemetryAgeS(ChargingOverview(updatedAt: "2026-12-07T10:00:00Z"), receivedAt: received))
        XCTAssertNil(ChargeStates.telemetryAgeS(ChargingOverview(), receivedAt: received))
    }
}
