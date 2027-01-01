import XCTest

/// Der ganze Weg im Simulator: in der App anmelden, Widget aus der Galerie auf den Home-Bildschirm legen, Werte aus
/// tools/mock_ems.py sehen. Prüft damit auch, dass die Widgets die Anmeldung der App im Schlüsselbund finden.
final class HomeScreenTests: XCTestCase {
    private let app = XCUIApplication()
    private let home = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    override func setUp() { continueAfterFailure = false }

    func testWidgetShowsValuesOfTheApp() {
        app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-EMSStill"]
        app.launch()
        type("127.0.0.1:8099", into: app.textFields["login.server"])
        type("admin", into: app.textFields["login.user"])
        type("geheim\n", into: app.secureTextFields["login.password"])
        let later = home.buttons["Not Now"]
        if later.waitForExistence(timeout: 3) { later.tap() }
        XCTAssertTrue(app.staticTexts["Energiefluss"].firstMatch.waitForExistence(timeout: 60), "Anmeldung fehlgeschlagen")

        XCUIDevice.shared.press(.home)
        Thread.sleep(forTimeInterval: 2)
        home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7)).press(forDuration: 2)
        // iOS 17: Plus-Knopf, ab iOS 18: „Bearbeiten“ → „Widget hinzufügen“
        let edit = home.buttons["Edit"]
        if edit.waitForExistence(timeout: 5) { edit.tap() }
        let add = home.buttons["Add Widget"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 5), home.debugDescription)
        add.tap()
        // Die App-Mediathek nebenan hat ein eigenes Suchfeld
        let search = home.searchFields.matching(NSPredicate(format: "identifier != 'dewey-search-field'")).firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10), home.debugDescription)
        shot("galerie")
        search.tap()
        search.typeText("Firlus")
        Thread.sleep(forTimeInterval: 2)
        let result = home.cells.containing(NSPredicate(format: "label CONTAINS 'Webservice Firlus'")).firstMatch
        XCTAssertTrue(result.waitForExistence(timeout: 60), home.debugDescription)
        result.tap()
        Thread.sleep(forTimeInterval: 5)
        shot("auswahl")
        let place = home.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).firstMatch
        XCTAssertTrue(place.waitForExistence(timeout: 10), home.debugDescription)
        place.tap()
        Thread.sleep(forTimeInterval: 2)
        XCUIDevice.shared.press(.home)

        // PV aus tools/mock/fixtures.json
        let value = home.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS '8,4 kW'")).firstMatch
        let found = value.waitForExistence(timeout: 40)
        // iOS kennt die Werte einige Sekunden, bevor der Simulator sie zeichnet
        Thread.sleep(forTimeInterval: 5)
        shot("home")
        XCTAssertTrue(found, home.debugDescription)
        XCTAssertGreaterThan(contrast(value.screenshot().image), 60, "Widget ist leer, obwohl iOS die Werte kennt")

        // Nach dem Abmelden dürfen die Werte nicht stehen bleiben
        // Wie ein Nutzer über das Widget öffnen. app.activate() bricht nach 60 s ab, das reicht im ausgelasteten Simulator
        // nicht immer: iOS zeichnet nach der Galerie noch alle Widget-Größen.
        let opened = Date()
        value.tap()
        let front = app.wait(for: .runningForeground, timeout: 120)
        print("Messung: App über das Widget geöffnet: \(front), \(String(format: "%.1f", Date().timeIntervalSince(opened))) s")
        XCTAssertTrue(front, "Das Widget öffnet die App nicht")
        openAccount()
        let leave = app.buttons["Auf diesem Gerät abmelden"]
        XCTAssertTrue(leave.waitForExistence(timeout: 10), app.debugDescription)
        for _ in 0..<12 where !leave.isHittable { app.swipeUp(velocity: .slow) }
        leave.tap()
        let confirm = app.alerts.buttons["Abmelden"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        let start = Date()
        XCUIDevice.shared.press(.home)
        let hint = home.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'In der App anmelden'")).firstMatch
        let cleared = hint.waitForExistence(timeout: 60)
        print("Messung: Widget nach dem Abmelden geleert: \(cleared), \(String(format: "%.1f", Date().timeIntervalSince(start))) s")
        Thread.sleep(forTimeInterval: 5)
        shot("home-abgemeldet")
        XCTAssertTrue(cleared, home.debugDescription)
        XCTAssertFalse(value.exists, "Alte Werte stehen nach dem Abmelden noch im Widget")
    }

    private func openAccount() {
        let bar = app.tabBars.buttons["Konto"]
        if bar.waitForExistence(timeout: 5) { return bar.tap() }
        let more = ["Mehr", "More"].map { app.tabBars.buttons[$0] }.first { $0.exists }
        more?.tap()
        let entry = app.staticTexts["Konto"].firstMatch
        XCTAssertTrue(entry.waitForExistence(timeout: 5), app.debugDescription)
        entry.tap()
    }

    /// Unterschied zwischen hellstem und dunkelstem Bildpunkt (0 bis 255).
    private func contrast(_ image: UIImage) -> Int {
        guard let cg = image.cgImage else { return 0 }
        var pixels = [UInt8](repeating: 0, count: cg.width * cg.height)
        pixels.withUnsafeMutableBytes { buffer in
            CGContext(data: buffer.baseAddress, width: cg.width, height: cg.height, bitsPerComponent: 8, bytesPerRow: cg.width,
                      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)?
                .draw(cg, in: CGRect(x: 0, y: 0, width: cg.width, height: cg.height))
        }
        return Int(pixels.max() ?? 0) - Int(pixels.min() ?? 0)
    }

    private func type(_ text: String, into field: XCUIElement) {
        XCTAssertTrue(field.waitForExistence(timeout: 20))
        for _ in 0..<6 where !field.isHittable { app.swipeUp(velocity: .slow) }
        field.tap()
        for _ in 0..<5 where field.value(forKey: "hasKeyboardFocus") as? Bool != true {
            Thread.sleep(forTimeInterval: 1)
            field.tap()
        }
        field.typeText(text)
    }

    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot(), quality: .medium)
        attachment.name = "widget-" + name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
