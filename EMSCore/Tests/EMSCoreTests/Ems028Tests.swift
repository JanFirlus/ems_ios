import XCTest
@testable import EMSCore

/// Neues aus EMS v0.28.0: Eingaben zum Ladevorgang, Fahrzeugzugänge, Energieberichte.
final class Ems028Tests: XCTestCase {
    private func point(_ status: String, vehicle: String = #"{"session_id":"s1","vehicle_id":"v1","vehicle_name":"Zoe"}"#,
                       mode: String = "pv") throws -> ChargePoint {
        try decode(ChargePoint.self, #"{"wallbox_id":"wb","name":"Garage","config":{"mode":"\#(mode)"},"status":\#(status),"vehicle":\#(vehicle)}"#)
    }

    // MARK: Ladevorgang

    func testSessionDraftSendsOnlyChanges() throws {
        var d = ChargeSessionDraft(try point(#"{"session":{"limit_kwh":7.5,"limit_soc":80}}"#))
        XCTAssertEqual("7,5", d.limitKwh)
        XCTAssertEqual("80", d.limitSoc)
        XCTAssertFalse(d.canSave)
        d.soc = "42"
        XCTAssertEqual(["soc_percent": .number(42)], d.body)
        d.limitKwh = " "
        d.limitSoc = "90"
        XCTAssertEqual(["soc_percent": .number(42), "limit_soc": .number(90), "limit_kwh": .null], d.body)
        XCTAssertTrue(d.canSave)
        d.limitSoc = "5"
        XCTAssertTrue(d.limitSocInvalid)
        XCTAssertFalse(d.canSave)
        d.limitSoc = "abc"
        XCTAssertFalse(d.valid)
    }

    func testSessionHints() throws {
        let p = try point(#"{"session":{"needs_soc":true,"battery_known":true,"limit_kwh":10}}"#)
        let s = try XCTUnwrap(ChargeSession.info(p))
        XCTAssertTrue(ChargeSession.asksForSoc(s))
        XCTAssertEqual("höchstens 10 kWh", ChargeSession.summary(s))
        XCTAssertEqual(["Ladestand unbekannt. Trag ihn ein, dann rechnet das EMS ihn mit der geladenen Energie hoch.",
                        "Die Wallbox meldet noch keine Energie, die Grenze in kWh greift erst danach."], ChargeSession.hints(p, s))
        let unknown = try point(#"{"session":{}}"#, vehicle: #"{"session_id":"s1"}"#, mode: "manual")
        XCTAssertEqual(["Für Werte in Prozent zuerst das Fahrzeug zuordnen.",
                        "Im Modus Manuell regelt das EMS nicht, die Ladegrenze greift dort nicht."],
                       ChargeSession.hints(unknown, ChargeSessionInfo()))
        XCTAssertNil(ChargeSession.info(try point(#"{"vehicle_connected":false,"session":{}}"#)))
        XCTAssertNil(ChargeSession.info(try point("{}")), "älteres EMS")
    }

    func testReachedLimitExplainsWhy() throws {
        func why(_ status: String) throws -> String? {
            let p = try point(status)
            return ChargeSummary.of(p, live: ChargeStates.of(p, ageS: 1), plan: nil, modes: [], fmtPower: wattFmt).why
        }
        XCTAssertEqual("Ladegrenze erreicht: 10 kWh in diesem Ladevorgang geladen.",
                       try why(#"{"online":true,"effective_mode":"off","released":false,"power_w":0,"session_limit":{"kind":"kwh","reason":"Ladegrenze erreicht: 10 kWh in diesem Ladevorgang geladen"}}"#))
        XCTAssertEqual("Mindestladestand: Ladestand unbekannt, lädt 10 kWh aus dem Netz",
                       try why(#"{"online":true,"min_charge":{"soc":null,"kwh":10,"reason":"Mindestladestand: Ladestand unbekannt, lädt 10 kWh aus dem Netz"}}"#))
    }

    // MARK: Fahrzeuge

    func testSoc() throws {
        let now = instant("2027-01-01T12:00:00Z")
        func soc(_ json: String) throws -> VehicleSoc.View {
            VehicleSoc.of(try decode(Vehicle.self, #"{"id":"1","name":"Zoe",\#(json)}"#), now: now)
        }
        XCTAssertEqual(.init(kind: .current, label: "64 %", detail: "vom Hersteller · Stand vor 5 min"),
                       try soc(#""soc_percent":64,"soc_source":"api","soc_at":"2027-01-01T11:55:00","soc_at_kind":"captured""#))
        XCTAssertEqual(.init(kind: .current, label: "40 %", detail: "von Hand eingegeben · vor 2 h"),
                       try soc(#""soc_percent":40,"soc_source":"manual","soc_at":"2027-01-01T10:00:00","soc_at_kind":"entered""#))
        XCTAssertEqual("hochgerechnet ab 40 % (von Hand eingegeben) · vor 2 h",
                       try soc(#""soc_percent":47.2,"soc_estimated":true,"soc_reported":40,"soc_source":"manual","soc_at":"2027-01-01T10:00:00","soc_at_kind":"entered""#).detail)
        XCTAssertEqual(.stale, try soc(#""soc_percent":64,"soc_at":"2027-01-01T02:00:00""#).kind)
        XCTAssertEqual("zuletzt 30 %", try soc(#""soc_last_percent":30"#).label)
        XCTAssertEqual(.unknown, try soc(#""soc_percent":null"#).kind)
    }

    func testVehicleLogin() throws {
        func login(_ json: String) throws -> VehicleAccess.Login? { VehicleAccess.login(try decode(VehicleLive.self, json)) }
        XCTAssertEqual(.start, try login(#"{"provider":"volvo","needs_login":true}"#))
        XCTAssertEqual(.start, try login(#"{"provider":"volvo","key_warning":"läuft ab"}"#))
        XCTAssertNil(try login(#"{"provider":"volvo"}"#))
        let volvo = "https://auth.volvocars.com/auth?redirect_uri=https%3A%2F%2Fems.example.org%2Fvolvo&state=x"
        XCTAssertEqual(.paste(URL(string: volvo)!, scheme: nil),
                       try login(#"{"provider":"volvo","needs_login":true,"login_paste":true,"login_url":"\#(volvo)"}"#))
        let peugeot = "https://idpcvs.peugeot.com/am/oauth2/authorize?redirect_uri=mymap%3A%2F%2Foauth2redirect%2Fde&state=x"
        XCTAssertEqual(.paste(URL(string: peugeot)!, scheme: "mymap"),
                       try login(#"{"provider":"peugeot","needs_login":true,"login_paste":true,"login_url":"\#(peugeot)"}"#))
        XCTAssertEqual(.start, try login(#"{"provider":"opel","needs_login":true,"login_paste":true,"login_url":"javascript:alert(1)"}"#))
        XCTAssertEqual(.code("AB-12", URL(string: "https://bmw.example/x")),
                       try login(#"{"provider":"bmw","needs_login":true,"login_user_code":"AB-12","login_url":"https://bmw.example/x"}"#))
        let paused = try decode(VehicleLive.self, #"{"provider":"myskoda","needs_login":true,"error":"ruht","error_type":"provider-paused"}"#)
        XCTAssertNil(VehicleAccess.login(paused))
        XCTAssertFalse(VehicleAccess.canRefresh(paused))
    }

    func testFinishLoginAndErrorText() async throws {
        let t = FakeTransport()
        let store = InMemorySessionStore()
        store.serverUrl = "http://ems.local"
        store.refreshToken = "r"
        t.on { r in
            switch r.url!.path {
            case "/api/v1/auth/refresh": return .init(status: 200, body: #"{"access_token":"a","expires_in":1800,"username":"jan","role":"admin"}"#)
            case "/api/v1/vehicles/v1/api-login/finish":
                let ok = r.httpBody.flatMap { JSONValue.parse($0)?["redirect_url"]?.stringValue } == "https://x/?code=1"
                return ok ? .init(status: 200, body: #"{"id":"v1","name":"Volvo"}"#)
                    : .init(status: 422, body: #"{"detail":{"message":"Kein Anmeldecode","type":"login-code-missing"}}"#)
            default: return nil
            }
        }
        let api = EmsApi(store: store, transport: t)
        let car = try await api.finishVehicleLogin("v1", redirectUrl: " https://x/?code=1\n")
        XCTAssertEqual("Volvo", car.name)
        do {
            _ = try await api.finishVehicleLogin("v1", redirectUrl: "falsch")
            XCTFail("Fehler erwartet")
        } catch let e as ApiException {
            XCTAssertEqual("Kein Anmeldecode", e.message)
        }
        let reports = try await api.loadReports()
        XCTAssertNil(reports, "EMS ohne Energieberichte")
    }

    func testMinSoc() throws {
        let v = try decode(Vehicle.self, #"{"id":"1","name":"Zoe","min_soc":30,"min_soc_boost":false,"min_kwh":7.5}"#)
        XCTAssertEqual("Ladestand unbekannt: lädt 7,5 kWh aus dem Netz, wenn 10 Minuten nach dem Anstecken keiner bekannt ist.",
                       MinSocDraft.note(v))
        var d = MinSocDraft(v)
        XCTAssertEqual(["min_soc": .number(30), "min_soc_boost": .bool(false), "min_kwh": .number(7.5)], d.body)
        d.minSoc = nil
        d.kwh = "0"
        XCTAssertEqual(["min_soc": .null, "min_soc_boost": .bool(false), "min_kwh": .number(0)], d.body)
        d.kwh = "101"
        XCTAssertFalse(d.valid)
        let old = MinSocDraft(try decode(Vehicle.self, #"{"id":"1","name":"Zoe"}"#))
        XCTAssertTrue(old.valid)
        XCTAssertNil(old.body["min_kwh"])
    }

    /// Nur-Lese-Anbieter und ruhende Zugänge bekommen auf der Uhr keinen Startknopf.
    func testWatchStartNeedsCommands() throws {
        func canStart(_ live: String) throws -> Bool {
            let list = try decode([WatchVehicleInfo].self, #"[{"id":"1","name":"Zoe","api_provider":"volvo","live":\#(live)}]"#)
            let summary = try decode(ChargingSummary.self, #"{"vehicles":[{"id":"1","name":"Zoe"}]}"#)
            return WatchData.vehicles(summary, list: list, overview: nil)[0].canStart
        }
        XCTAssertFalse(try canStart(#"{"supports_commands":false}"#))
        XCTAssertFalse(try canStart(#"{"supports_commands":true,"error_type":"provider-paused"}"#))
        XCTAssertFalse(try canStart("null"))
        XCTAssertTrue(try canStart(#"{"supports_commands":true}"#))
        XCTAssertTrue(try canStart("{}"), "älteres EMS")
    }

    // MARK: Energieberichte

    func testReportSteps() {
        XCTAssertEqual("2026-03-30", EnergyReports.step("day", "2026-03-29", 1))
        XCTAssertEqual("2027-01-04", EnergyReports.step("week", "2026-12-28", 1))
        XCTAssertEqual("2025-12-01", EnergyReports.step("month", "2026-01-01", -1))
        XCTAssertEqual("2025-01-01", EnergyReports.step("year", "2026-01-01", -1))
        XCTAssertEqual("Dezember 2026", EnergyReports.title("month", "2026-12-01"))
        XCTAssertEqual("28.12.2026 – 03.01.2027", EnergyReports.title("week", "2026-12-28"))
        XCTAssertEqual("Do., 31.12.2026", EnergyReports.title("day", "2026-12-31"))
    }

    func testReportOverview() throws {
        let o = try decode(ReportsOverview.self, """
        {"settings":{"periods":["day"],"method":"ai","provider":"openai"},"ai":{"available":false,"providers":[]},
         "latest":{"day":"2026-12-31","month":"2026-12-01"},"first_day":"2026-12-30",
         "unread":[{"period":"month","start":"2026-12-01"},{"period":"day","start":"2026-12-30"},{"period":"day","start":"2026-12-31"}]}
        """)
        XCTAssertEqual(["day", "month"], EnergyReports.fresh(o).map(\.period))
        XCTAssertTrue(EnergyReports.canGoBack(o, "2026-12-31"))
        XCTAssertFalse(EnergyReports.canGoBack(o, "2026-12-30"))
        XCTAssertFalse(EnergyReports.canGoForward(o, "day", "2026-12-31"))
        XCTAssertEqual("täglich", EnergyReports.choiceText(o.settings))
        XCTAssertEqual(["periods": .array(["day", "month"]), "method": "ai", "provider": "openai"],
                       EnergyReports.body(o.settings, "month", on: true))
    }

    func testReportComparison() throws {
        func metric(_ key: String, _ v: Double, _ r: Double, _ pct: Double?, basis: String = "full", units: Int = 31) -> ReportMetric {
            ReportMetric(key: key, value: v, reference: r, diff: v - r, diffPct: pct, basis: basis, units: units)
        }
        var r = EnergyReport(period: "month", start: "2026-05-01", end: "2026-05-31", hasData: true, unitsMeasured: 20, unitsExpected: 31)
        r.values = [ReportValue(key: "consumption", label: "Verbrauch", better: "down", value: 310, units: 31),
                    ReportValue(key: "autarky", label: "Autarkie", unit: "pct", better: "up", value: 60, units: 31),
                    ReportValue(key: "heatpump", label: "Heizung", better: "down", value: 50, units: 20, complete: false)]
        XCTAssertEqual([nil, nil, "Teilsumme, gemessen: 20 von 31 Tagen"], EnergyReports.tiles(r).map(\.sub))
        XCTAssertEqual("Nicht vollständig gemessen: 20 von 31 Tagen. Werte sind Teilsummen.", EnergyReports.gaps(r))
        var c = ReportComparison(key: "previous_month", label: "Vormonat", start: "2026-04-01", unitsExpected: 30, available: true)
        c.metrics = [metric("consumption", 310, 300, 3.3), metric("autarky", 60, 50, nil),
                     metric("heatpump", 50, 60, -16.7, basis: "common", units: 20)]
        let out = EnergyReports.comparison(r, c)
        XCTAssertEqual(["+3 %", "+10 Punkte", "−17 %"], out.rows.map(\.change))
        XCTAssertEqual([.bad, .good, .good], out.rows.map(\.tone))
        XCTAssertEqual("20 gemeinsame Tage", out.rows[2].scope)
        XCTAssertEqual("Unterschiedlich lang: 31 gegenüber 30 Tagen.", out.note)
        c.metrics = [metric("consumption", 300.04, 300, 0)]
        XCTAssertEqual("±0 %", EnergyReports.comparison(r, c).rows[0].change)
        XCTAssertEqual("±0,0 kWh", EnergyReports.comparison(r, c).rows[0].amount)
        XCTAssertEqual(.neutral, EnergyReports.comparison(r, c).rows[0].tone)
        c.available = false
        XCTAssertEqual("Für diesen Zeitraum gibt es keine vergleichbaren Messwerte.", EnergyReports.comparison(r, c).note)
    }

    /// Antworten eines echten EMS v0.28.0 (Demodaten), zugleich Vorlage der Oberflächentests.
    func testReportsOfRealServer() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let data = try Data(contentsOf: root.appendingPathComponent("tools/mock/reports.json"))
        let all = try EmsApi.decoder.decode([String: JSONValue].self, from: data)
        for period in EnergyReports.periods {
            let json = try EmsApi.encoder.encode(try XCTUnwrap(all["/api/v1/reports/" + period]))
            let r = try EmsApi.decoder.decode(EnergyReport.self, from: json)
            XCTAssertTrue(r.hasData)
            XCTAssertFalse(EnergyReports.tiles(r).isEmpty)
            for c in r.comparisons where c.available { XCTAssertEqual(c.metrics.count, EnergyReports.comparison(r, c).rows.count) }
        }
    }
}
