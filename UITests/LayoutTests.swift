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
                            ("KI", "assistent"), ("Konto", "konto")] {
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
        if !saturday.isSelected { XCTFail("Samstag nach dem Tippen nicht gewählt. \(probeWeekdays())") }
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
        for (tab, marker) in [("Konto", "Angemeldet als"), ("KI", "Assistent")] {
            open(tab)
            let page = tab == "KI" ? app.navigationBars[marker] : app.staticTexts[marker]
            XCTAssertTrue(page.waitForExistence(timeout: 10), "\(tab) nicht offen")
            for step in ["quer", "hoch"] {
                rotate(step == "quer" ? .landscapeLeft : .portrait)
                shot("mehr-\(tab.lowercased())-\(step)-1")
                XCTAssertTrue(page.waitForExistence(timeout: 5), "\(tab) nach dem Drehen (\(step)) weg, zu sehen: "
                    + app.navigationBars.allElementsBoundByIndex.map(\.identifier).joined(separator: ", "))
            }
        }
    }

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
        XCTAssertTrue(notice.exists)
        try capture("demo-laden")
        open("Geräte")
        XCTAssertTrue(app.staticTexts["Schalter"].waitForExistence(timeout: 10))
        XCTAssertTrue(notice.exists)
        XCTAssertEqual(0, app.switches.count)
        XCTAssertEqual(0, app.sliders.count)
        open("Konto")
        XCTAssertTrue(app.staticTexts["Demo, nur ansehen"].waitForExistence(timeout: 10))
        XCTAssertTrue(notice.exists)
        try capture("demo-konto")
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
        app.terminate()
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Energiefluss"].firstMatch.waitForExistence(timeout: 20))
        try capture("gross-uebersicht")
        open("Laden")
        try capture("gross-laden")
    }

    // MARK: Hilfen

    private func launch() {
        // Eigener Server über 127.0.0.1, die Demo über localhost: für die App zwei verschiedene Server
        app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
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
        XCTAssertTrue(app.staticTexts["Energiefluss"].firstMatch.waitForExistence(timeout: 20), "Anmeldung fehlgeschlagen")
    }

    private func type(_ text: String, into field: XCUIElement) {
        tapWhenVisible(field)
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

    private func tapWhenVisible(_ element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: 10), "\(element) fehlt")
        for _ in 0..<12 where !element.isHittable { app.swipeUp(velocity: .slow) }
        element.tap()
        settle()
    }

    /// Welche Wochentage reagieren, an welcher Stelle, und was liegt dort sonst noch?
    private func probeWeekdays() -> String {
        var out: [String] = []
        for day in ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"] {
            let button = app.buttons[day].firstMatch
            for (x, y) in [(0.5, 0.5), (0.1, 0.5), (0.9, 0.5), (0.5, 0.1), (0.5, 0.9)] {
                let before = button.isSelected
                button.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)).tap()
                let quick = button.isSelected
                settle()
                out.append("\(day)@\(x),\(y): \(before)>\(quick)>\(button.isSelected)")
            }
        }
        let spot = CGPoint(x: app.buttons["Sa"].firstMatch.frame.midX, y: app.buttons["Sa"].firstMatch.frame.midY)
        func walk(_ node: XCUIElementSnapshot) {
            if node.frame.contains(spot) { out.append("\(node.elementType.rawValue) '\(node.label)' \(node.identifier) \(node.frame)") }
            node.children.forEach(walk)
        }
        if let root = try? app.snapshot() { walk(root) }
        return out.joined(separator: " | ")
    }

    private func settle() { Thread.sleep(forTimeInterval: 1.2) }

    /// Das laufende Fenster dreht sich im Simulator auch bei Safari nicht (in [rotate] nachgemessen).
    private static var simulatorStuck = false

    private func rotate(_ orientation: UIDeviceOrientation) {
        if Self.simulatorStuck, turnViaSafari(orientation) { return }
        XCUIDevice.shared.orientation = orientation
        if turned(app, orientation) { settle(); return }
        // Wird eine Drehung verschluckt, bleibt der gemerkte Wert stehen: einmal über Umwege neu setzen
        XCUIDevice.shared.orientation = orientation.isLandscape ? .portrait : .landscapeRight
        settle()
        XCUIDevice.shared.orientation = orientation
        if turned(app, orientation) { settle(); return }

        // Gegenprobe: Dreht sich das laufende Safari hier, liegt es an der App, sonst am Simulator
        let frame = app.frame
        let opposite: UIDeviceOrientation = orientation.isLandscape ? .portrait : .landscapeLeft
        let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        XCUIDevice.shared.orientation = opposite
        safari.launch()
        let ready = turned(safari, opposite)
        XCUIDevice.shared.orientation = orientation
        let reference = turned(safari, orientation)
        print("warning: App/ Drehung nach \(orientation.rawValue): App \(frame), Safari vorher bereit \(ready), gedreht \(reference)")
        Self.simulatorStuck = ready && !reference
        if Self.simulatorStuck, turnViaSafari(orientation) { return }
        app.activate()
        settle()
        XCTFail("Fenster dreht nicht nach \(orientation.isLandscape ? "quer" : "hoch"): \(frame), Safari bereit \(ready), gedreht \(reference)")
    }

    /// Ein neu gestartetes Safari übernimmt die Lage, danach auch die App. Sie läuft dabei weiter, ihr Zustand muss bleiben.
    private func turnViaSafari(_ orientation: UIDeviceOrientation) -> Bool {
        XCUIDevice.shared.orientation = orientation
        if turned(app, orientation) { settle(); return true }
        let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        safari.terminate()
        safari.launch()
        app.activate()
        settle()
        return turned(app, orientation)
    }

    private func turned(_ target: XCUIApplication, _ orientation: UIDeviceOrientation) -> Bool {
        for _ in 0..<10 {
            if (target.frame.width > target.frame.height) == orientation.isLandscape { return true }
            Thread.sleep(forTimeInterval: 0.3)
        }
        return false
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
            app.swipeDown(velocity: .fast)
            app.swipeDown(velocity: .fast)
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
