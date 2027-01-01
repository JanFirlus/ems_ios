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
        XCTAssertTrue(app.staticTexts["Energiefluss"].firstMatch.waitForExistence(timeout: 20), "Anmeldung fehlgeschlagen")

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
        XCTAssertTrue(result.waitForExistence(timeout: 10), home.debugDescription)
        result.tap()
        Thread.sleep(forTimeInterval: 2)
        shot("auswahl")
        let place = home.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).firstMatch
        XCTAssertTrue(place.waitForExistence(timeout: 10), home.debugDescription)
        place.tap()
        Thread.sleep(forTimeInterval: 2)
        XCUIDevice.shared.press(.home)

        // PV aus tools/mock/fixtures.json
        let value = home.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS '8,4 kW'")).firstMatch
        let found = value.waitForExistence(timeout: 40)
        shot("home")
        XCTAssertTrue(found, home.debugDescription)
    }

    private func type(_ text: String, into field: XCUIElement) {
        XCTAssertTrue(field.waitForExistence(timeout: 20))
        for _ in 0..<6 where !field.isHittable { app.swipeUp(velocity: .slow) }
        field.tap()
        field.typeText(text)
    }

    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot(), quality: .medium)
        attachment.name = "widget-" + name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
