import XCTest

/// Läuft gegen tools/mock_ems.py: jede Ansicht hoch und quer mit Screenshot, dazu die Prüfung, dass kein Text
/// seitlich aus dem Fenster ragt oder einen anderen überdeckt.
final class LayoutTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDown() {
        XCUIDevice.shared.orientation = .portrait
    }

    // MARK: Tests

    func testAllScreensAsAdmin() throws {
        login()
        for (tab, name) in [("Übersicht", "uebersicht"), ("Laden", "laden"), ("Heizung", "heizung"), ("Geräte", "geraete"),
                            ("Konto", "konto")] {
            open(tab)
            try capture(name)
        }
    }

    func testSubScreens() throws {
        login()
        open("Geräte")
        app.buttons["Stromkreise"].tap()
        try capture("stromkreise")
        open("Laden")
        tapWhenVisible(app.buttons["Abrechnung öffnen"])
        try capture("abrechnung")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.buttons["Hilfe"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Lademodus"].waitForExistence(timeout: 10))
        try capture("hilfe")
    }

    /// Zählerstand zum Jahreswechsel mit Hinweis zur Jahresabrechnung.
    func testYearEndReadings() throws {
        login()
        let note = app.staticTexts["Das EMS hat den Stand für Bezug selbst als Zählerstand zu Beginn der Jahresabrechnung übernommen."]
        scrollTo(note)
        XCTAssertTrue(app.staticTexts["Stand am 31.12.2026, 24:00 Uhr"].exists)
        XCTAssertTrue(app.staticTexts["24.318,4 kWh"].exists)
        XCTAssertTrue(app.staticTexts["11.052,7 kWh"].exists)
        try checkTexts("Zählerstand zum Jahreswechsel")
        shot("jahreswechsel-hoch-1")
    }

    /// Energieberichte: neuen Bericht öffnen, Zeitraum wechseln, blättern, Auswahl ändern.
    func testEnergyReports() throws {
        login()
        tapWhenVisible(app.buttons["Neu: Dezember 2026"])
        XCTAssertTrue(app.staticTexts["Dezember 2026"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Zusammenfassung"].waitForExistence(timeout: 10))
        try capture("berichte")
        app.buttons["Woche"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["21.12.2026 – 27.12.2026"].waitForExistence(timeout: 10))
        app.buttons["Früher"].tap()
        XCTAssertTrue(app.staticTexts["14.12.2026 – 20.12.2026"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Zusammenfassung"].waitForExistence(timeout: 10))
        let daily = app.switches["Täglich"].firstMatch
        scrollTo(daily)
        XCTAssertEqual("1", daily.value as? String)
        daily.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        XCTAssertTrue(daily.wait(for: "0"), "Auswahl nicht gespeichert")
        try checkTexts("Berichte, Auswahl")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons["Berichte öffnen"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Neu: Dezember 2026"].waitForNonExistence(timeout: 10), "Gelesener Bericht noch als neu gemeldet")
    }

    /// Fahrzeuge: Anmeldung mit eingefügter Adresse und Mindestladestand.
    func testVehicles() throws {
        login()
        open("Laden")
        tapWhenVisible(app.buttons["Fahrzeuge öffnen"])
        let start = app.buttons["Bei Volvo anmelden"]
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        try capture("fahrzeuge")
        tapWhenVisible(start)
        let field = app.textFields["Adresse nach der Anmeldung"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        try capture("fahrzeuge-anmeldung")
        type("https://example.com/back?code=abc\n", into: field)
        tapWhenVisible(app.buttons["Anmeldung abschließen"])
        XCTAssertTrue(field.waitForNonExistence(timeout: 10), "Anmeldung nicht abgeschlossen")
        XCTAssertTrue(app.staticTexts["71 %"].waitForExistence(timeout: 5))
    }

    /// Ladestand von Hand: steht offen, wenn das EMS ihn braucht, und klappt nach dem Übernehmen zu.
    func testChargeSession() throws {
        login()
        open("Laden")
        let soc = app.textFields["Ladestand jetzt (%)"]
        XCTAssertTrue(soc.waitForExistence(timeout: 10), "Eingabe bei unbekanntem Ladestand nicht offen")
        let apply = app.buttons["Übernehmen"].firstMatch
        XCTAssertFalse(apply.isEnabled)
        type("45", into: soc)
        type("80", into: app.textFields["Stopp bei (%)"])
        try checkTexts("Ladestand eingeben")
        shot("ladestand-hoch-1")
        tapWhenVisible(apply)
        XCTAssertTrue(app.staticTexts["45 % eingegeben · Stopp bei 80 %"].waitForExistence(timeout: 10)
            || app.buttons.matching(NSPredicate(format: "label CONTAINS '45 % eingegeben · Stopp bei 80 %'")).firstMatch.exists)
        XCTAssertTrue(soc.waitForNonExistence(timeout: 5))
    }

    /// Drehen darf weder Bereich noch geöffnete Unterseite noch Eingaben verlieren.
    func testStateSurvivesRotation() throws {
        login()
        open("Laden")
        tapWhenVisible(app.buttons["Abfahrtszeiten öffnen"])
        let create = app.buttons["Abfahrt anlegen"]
        XCTAssertTrue(create.waitForExistence(timeout: 10))
        create.tap()
        XCTAssertTrue(app.staticTexts["Neue Abfahrt"].waitForExistence(timeout: 5))
        settle()
        let saturday = app.buttons["Sa"].firstMatch
        saturday.tap()
        settle()
        XCTAssertTrue(saturday.isSelected, "Samstag nach dem Tippen nicht gewählt")
        try capture("abfahrt")
        rotate(.landscapeLeft)
        XCTAssertTrue(app.staticTexts["Neue Abfahrt"].exists, "Formular nach dem Drehen weg")
        XCTAssertTrue(app.buttons["Sa"].firstMatch.isSelected, "Eingabe nach dem Drehen weg")
        rotate(.portrait)
        XCTAssertTrue(app.staticTexts["Neue Abfahrt"].exists)
        XCTAssertTrue(app.buttons["Sa"].firstMatch.isSelected)
    }

    /// Bereiche, die mit Tableiste unter „Mehr“ liegen, müssen den Wechsel zur Seitenleiste und zurück überstehen.
    func testOverflowTabSurvivesRotation() throws {
        login()
        #if AI_ASSISTANT
        let pages = [("Konto", "Angemeldet als"), ("KI", "Assistent")]
        #else
        let pages = [("Konto", "Angemeldet als")]
        #endif
        for (tab, marker) in pages {
            open(tab)
            let page = tab == "KI" ? app.navigationBars[marker] : app.staticTexts[marker]
            XCTAssertTrue(page.waitForExistence(timeout: 10), "\(tab) nicht offen")
            for step in ["quer", "hoch", "quer", "hoch"] {
                rotate(step == "quer" ? .landscapeLeft : .portrait)
                shot("mehr-\(tab.lowercased())-\(step)-1")
                XCTAssertTrue(page.waitForExistence(timeout: 5), "\(tab) nach dem Drehen (\(step)) weg, zu sehen: "
                    + app.navigationBars.allElementsBoundByIndex.map(\.identifier).joined(separator: ", "))
            }
        }
    }

    #if !AI_ASSISTANT
    /// Ohne EMS_AI_ASSISTANT gibt es die KI in der App nicht, auch wenn das EMS sie eingeschaltet hat.
    func testAppWithoutAssistant() throws {
        login()
        open("Konto")
        XCTAssertTrue(app.staticTexts["Funktionen"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.switches.matching(NSPredicate(format: "label BEGINSWITH 'Ladeabrechnung'")).firstMatch
            .waitForExistence(timeout: 10))
        checkNoAssistant("Konto")
        XCTAssertFalse(app.staticTexts["Datenschutz"].exists)
        app.buttons["Hilfe"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Laden: Seite 1"].waitForExistence(timeout: 10))
        checkNoAssistant("Hilfe")
        app.buttons["Fertig"].tap()
        settle()
        XCTAssertFalse(app.buttons["nav.KI"].exists)
        XCTAssertFalse(app.tabBars.buttons["KI"].exists)
        XCTAssertFalse(app.tabBars.buttons["Mehr"].exists, "Fünf Bereiche passen in die Tab-Leiste")
    }

    private func checkNoAssistant(_ place: String) {
        let hits = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'KI-' OR label CONTAINS 'Assistent'"))
        XCTAssertEqual(0, hits.count, "\(place): \(hits.firstMatch.exists ? hits.firstMatch.label : "")")
    }
    #endif

    #if AI_ASSISTANT
    /// Zustimmung zum KI-Assistenten: ablehnen, zustimmen, fragen, Anbieter wechseln, widerrufen.
    func testAssistantConsent() throws {
        login()
        open("KI")
        let title = app.staticTexts["Nutzung externer KI-Dienste"]
        let input = app.descendants(matching: .any)["assistant.input"].firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Beispielfirma A GmbH"].exists)
        XCTAssertFalse(input.exists, "Eingabe vor der Zustimmung")
        try capture("ki-hinweis")
        tapWhenVisible(app.buttons["consent.decline"])
        XCTAssertTrue(app.staticTexts["KI-Assistent gesperrt"].waitForExistence(timeout: 5))
        XCTAssertFalse(input.exists, "Eingabe nach Ablehnung")
        shot("ki-abgelehnt-hoch-1")
        tapWhenVisible(app.buttons["consent.reconsider"])
        tapWhenVisible(app.buttons["consent.accept"])
        XCTAssertTrue(input.waitForExistence(timeout: 10), "Assistent nach Zustimmung gesperrt")
        let suggestion = app.buttons["Wann ist Strom heute am günstigsten?"]
        XCTAssertTrue(suggestion.waitForExistence(timeout: 5), "Vorschläge nach Zustimmung nicht sichtbar, Texte: "
            + app.staticTexts.allElementsBoundByIndex.map { "\($0.label.prefix(40)) \($0.frame)" }.joined(separator: ", "))
        suggestion.tap()
        XCTAssertTrue(app.staticTexts["Antwort der Attrappe"].waitForExistence(timeout: 10))
        shot("ki-chat-hoch-1")

        // Zustimmung gilt je Anbieter
        app.buttons["Anbieter A"].firstMatch.tap()
        app.buttons["Anbieter B · demo"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Beispielfirma B GmbH"].waitForExistence(timeout: 5))
        XCTAssertFalse(input.exists, "Eingabe ohne Zustimmung für Anbieter B")

        // Zurück zu Anbieter A; der Knopf in der Navigationsleiste muss antippbar sein
        app.buttons["Anbieter B"].firstMatch.tap()
        app.buttons["Anbieter A · demo"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Antwort der Attrappe"].waitForExistence(timeout: 5))
        let restart = app.buttons["Neues Gespräch"].firstMatch
        XCTAssertTrue(restart.isHittable, "„Neues Gespräch“ nicht antippbar: \(restart.frame), Leisten: "
            + app.navigationBars.allElementsBoundByIndex.map { "\($0.identifier) \($0.frame)" }.joined(separator: ", "))

        open("Konto")
        let revoke = app.buttons["consent.revoke"]
        tapWhenVisible(revoke)
        app.alerts.buttons["Widerrufen"].tap()
        XCTAssertTrue(revoke.waitForNonExistence(timeout: 10), "Zustimmung nach Widerruf noch da")
        shot("ki-widerrufen-hoch-1")
        try checkTexts("Datenschutz nach Widerruf")
        open("KI")
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["Antwort der Attrappe"].exists, "Gespräch nach Widerruf noch da")
    }

    func testAssistantLargeType() throws {
        login()
        relaunchWithLargeType()
        open("KI")
        XCTAssertTrue(app.staticTexts["Nutzung externer KI-Dienste"].waitForExistence(timeout: 10))
        try capture("gross-ki-hinweis")
    }
    #endif

    func testDemoIsReadOnly() throws {
        launch()
        try capture("anmeldung")
        app.buttons["login.demo"].tap()
        XCTAssertTrue(app.staticTexts["Energiefluss"].firstMatch.waitForExistence(timeout: 20))
        let notice = app.staticTexts["Demo – nur Ansicht, keine Steuerung oder Konfigurationsänderung"]
        XCTAssertTrue(notice.waitForExistence(timeout: 10))
        open("Laden")
        XCTAssertTrue(app.staticTexts["Lademodus"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["⏸ Pausieren"].exists)
        XCTAssertFalse(app.textFields["Ladestand jetzt (%)"].exists)
        XCTAssertTrue(notice.exists)
        try capture("demo-laden")
        open("Geräte")
        XCTAssertTrue(app.staticTexts["Schalter"].waitForExistence(timeout: 10))
        XCTAssertTrue(notice.exists)
        XCTAssertEqual(0, app.switches.count)
        XCTAssertEqual(0, app.sliders.count)
        open("Konto")
        XCTAssertTrue(app.staticTexts["Demo, nur ansehen"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["Zustimmung zum KI-Assistenten"].exists)
        XCTAssertFalse(app.buttons["nav.KI"].exists || app.tabBars.buttons["KI"].exists, "KI-Assistent in der Demo")
        XCTAssertTrue(notice.exists)
        try capture("demo-konto")
    }

    /// Rechtstexte: alle ohne Anmeldung lesbar und unter Konto → Rechtliches.
    func testLegal() throws {
        launch()
        let docs = [("impressum", "Kontakt"), ("datenschutz", "1 Verantwortlicher und Kontakt"),
                    ("nutzungsbedingungen", "§ 1 Anbieter und Geltung"), ("sicherheit", "1 Zweck und Grenzen"),
                    ("lizenzen", "In dieser App"), ("support", "Damit wir schnell helfen können")]
        for (doc, text) in docs {
            tapWhenVisible(app.buttons["login.\(doc)"])
            closeLegal(expecting: text)
        }
        login()
        open("Konto")
        for (doc, text) in docs {
            tapWhenVisible(app.buttons["legal.\(doc)"])
            XCTAssertTrue(app.staticTexts[text].waitForExistence(timeout: 10), "\(doc): Text fehlt")
            for (orientation, suffix) in [(UIDeviceOrientation.portrait, "hoch"), (.landscapeLeft, "quer")] {
                rotate(orientation)
                shot("recht-\(doc)-\(suffix)-1")
                try checkTexts("\(doc) \(suffix)")
            }
            rotate(.portrait)
            closeLegal(expecting: text)
        }
        for label in ["App-Version", "Buildnummer"] {
            XCTAssertTrue(app.staticTexts[label].exists, "\(label) fehlt")
        }
        shot("recht-liste-hoch-1")
        try checkTexts("Rechtliches")
    }

    private func closeLegal(expecting text: String) {
        XCTAssertTrue(app.staticTexts[text].waitForExistence(timeout: 10), "\(text) fehlt")
        app.buttons["Fertig"].tap()
        settle()
    }

    /// Läuft in layout.yml als eigener Durchgang mit dunkel gestelltem Simulator.
    func testDarkMode() throws {
        login()
        XCTAssertEqual(XCUIDevice.shared.appearance, .dark, "Simulator steht nicht auf dunkel")
        try capture("dunkel-uebersicht")
        open("Laden")
        try capture("dunkel-laden")
    }

    func testLargeType() throws {
        login()
        relaunchWithLargeType()
        try capture("gross-uebersicht")
        open("Laden")
        try capture("gross-laden")
    }

    // MARK: Hilfen

    private func relaunchWithLargeType() {
        app.terminate()
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Energiefluss"].firstMatch.waitForExistence(timeout: 20))
    }

    private func launch() {
        // Eigener Server über 127.0.0.1, die Demo über localhost: für die App zwei verschiedene Server
        app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-EMSStill"]
        app.launch()
        // Anmeldung eines früheren Tests
        if !app.buttons["login.submit"].waitForExistence(timeout: 5) {
            open("Konto")
            let leave = app.buttons["Auf diesem Gerät abmelden"].exists ? app.buttons["Auf diesem Gerät abmelden"] : app.buttons["Demo verlassen"]
            tapWhenVisible(leave)
            app.alerts.buttons["Abmelden"].tap()
            XCTAssertTrue(app.buttons["login.submit"].waitForExistence(timeout: 10))
        }
    }

    private func login() {
        launch()
        type("127.0.0.1:8099", into: app.textFields["login.server"])
        type("admin", into: app.textFields["login.user"])
        type("geheim\n", into: app.secureTextFields["login.password"])
        // iOS bietet an, das Passwort zu sichern
        let later = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Not Now"]
        if later.waitForExistence(timeout: 3) { later.tap() }
        for label in ["Jetzt nicht", "Not Now"] where app.buttons[label].exists { app.buttons[label].tap() }
        XCTAssertTrue(app.staticTexts["Energiefluss"].firstMatch.waitForExistence(timeout: 60), "Anmeldung fehlgeschlagen")
    }

    private func type(_ text: String, into field: XCUIElement) {
        tapWhenVisible(field)
        // Im frisch gestarteten Simulator lädt die Tastatur noch, der erste Tipp setzt dann keinen Fokus
        for _ in 0..<5 where field.value(forKey: "hasKeyboardFocus") as? Bool != true {
            settle()
            field.tap()
        }
        if let old = field.value as? String, !old.isEmpty, old != field.placeholderValue, field.elementType == .textField {
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count))
        }
        field.typeText(text)
    }

    private func open(_ tab: String) {
        let side = app.buttons["nav.\(tab)"]
        if side.waitForExistence(timeout: 2) { side.tap(); settle(); return }
        let bar = app.tabBars.buttons[tab]
        if bar.exists {
            bar.tap()
        } else {
            let more = ["Mehr", "More"].map { app.tabBars.buttons[$0] }.first { $0.exists }
            more?.tap()
            settle()
            if !app.staticTexts[tab].firstMatch.exists { more?.tap() }
            app.staticTexts[tab].firstMatch.tap()
        }
        settle()
    }

    private func scrollTo(_ element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: 10), "\(element) fehlt")
        for _ in 0..<12 where !element.isHittable { app.swipeUp(velocity: .slow) }
    }

    private func tapWhenVisible(_ element: XCUIElement) {
        scrollTo(element)
        // Nachgeladene Karten verschieben den Inhalt, der Tipp ginge sonst daneben
        var frame = CGRect.null
        for _ in 0..<10 where frame != element.frame {
            frame = element.frame
            Thread.sleep(forTimeInterval: 0.3)
        }
        element.tap()
        settle()
    }

    private func settle() { Thread.sleep(forTimeInterval: 1.2) }

    private func rotate(_ orientation: UIDeviceOrientation) {
        XCUIDevice.shared.orientation = orientation
        for _ in 0..<20 {
            if (app.frame.width > app.frame.height) == orientation.isLandscape { settle(); return }
            Thread.sleep(forTimeInterval: 0.3)
        }
        let side = orientation.isLandscape ? "quer" : "hoch"
        shot("drehung-\(side)-1")
        XCTFail("Fenster dreht nicht nach \(side): \(app.frame)")
    }

    /// Zurück an den Anfang. Kein app.swipeDown: Das beginnt im niedrigen Querformat des iPhone SE am oberen Rand
    /// und zieht die Mitteilungszentrale herunter, darunter dreht sich keine App.
    private func scrollBack() {
        for _ in 0..<2 {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.4))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.8)),
                       withVelocity: .fast, thenHoldForDuration: 0)
        }
        settle()
    }

    private func capture(_ name: String) throws {
        for (orientation, suffix) in [(UIDeviceOrientation.portrait, "hoch"), (.landscapeLeft, "quer")] {
            rotate(orientation)
            shot("\(name)-\(suffix)-1")
            try checkTexts("\(name) \(suffix)")
            app.swipeUp(velocity: .slow)
            settle()
            shot("\(name)-\(suffix)-2")
            try checkTexts("\(name) \(suffix), gescrollt")
            scrollBack()
        }
        rotate(.portrait)
    }

    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot(), quality: .medium)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// Texte in Scrollbereichen: innerhalb der Fensterbreite und ohne Überdeckung.
    private func checkTexts(_ place: String) throws {
        let root = try app.snapshot()
        let window = root.frame
        var texts: [(String, CGRect)] = []
        func walk(_ node: XCUIElementSnapshot, inScroll: Bool) {
            let scroll = inScroll || node.elementType == .scrollView
            if scroll, node.elementType == .staticText, node.children.isEmpty, !node.label.isEmpty, node.frame.height > 1,
               node.frame.intersects(window) {
                texts.append((node.label, node.frame))
            }
            node.children.forEach { walk($0, inScroll: scroll) }
        }
        walk(root, inScroll: false)
        for (label, frame) in texts where frame.minX < window.minX - 1 || frame.maxX > window.maxX + 1 {
            XCTFail("\(place): „\(label)“ ragt aus dem Fenster: \(frame) in \(window)")
        }
        for i in texts.indices {
            for j in texts.indices where j > i {
                let overlap = texts[i].1.intersection(texts[j].1)
                if !overlap.isNull, overlap.width > 4, overlap.height > 4 {
                    XCTFail("\(place): „\(texts[i].0)“ überdeckt „\(texts[j].0)“ \(texts[i].1) \(texts[j].1)")
                }
            }
        }
    }
}

private extension XCUIElement {
    func wait(for value: String) -> Bool {
        let done = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: self)
        return XCTWaiter().wait(for: [done], timeout: 10) == .completed
    }
}
