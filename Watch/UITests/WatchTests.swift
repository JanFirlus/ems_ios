import XCTest

/// Läuft gegen tools/mock_ems.py. Die Anmeldung kommt statt vom iPhone aus der Umgebung (nur Debug-Build).
final class WatchTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() { continueAfterFailure = false }

    private func launch(_ login: String) {
        app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launchEnvironment["EMS_WATCH_LOGIN"] = login
        app.launch()
    }

    private func login(_ user: String) -> String {
        """
        {"server":"http://localhost:8099","username":"\(user)","role":"user","refreshToken":"refresh-\(user)","demo":\(user == "demo")}
        """
    }

    func testWithoutLogin() {
        launch("")
        XCTAssertTrue(text("Verbinden").waitForExistence(timeout: 20))
        shot("abgemeldet")
    }

    func testReleaseAsksForWallbox() {
        launch(login("admin"))
        XCTAssertTrue(text("8,4 kW").waitForExistence(timeout: 30), "PV fehlt")
        shot("start-1")
        let car = element("vehicle.demo-vehicle-elroq")
        reach(car)
        shot("start-2")
        car.tap()
        XCTAssertTrue(text("Elroq").waitForExistence(timeout: 10))
        shot("fahrzeug")
        let release = app.buttons["Laden freigeben"]
        reach(release)
        release.tap()
        XCTAssertTrue(text("An welcher Wallbox?").waitForExistence(timeout: 10))
        shot("wallbox-wahl")
        let box = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Garage'")).firstMatch
        reach(box)
        box.tap()
        XCTAssertTrue(text("freigegeben").waitForExistence(timeout: 10))
        shot("freigegeben")
    }

    func testStopAndConnectionTest() {
        launch(login("admin"))
        let car = element("vehicle.demo-vehicle-elroq")
        reach(car)
        car.tap()
        let stop = app.buttons["Laden stoppen"]
        reach(stop)
        stop.tap()
        XCTAssertTrue(text("Gestoppt bis zum Abstecken").waitForExistence(timeout: 10))
        shot("gestoppt")
        app.navigationBars.buttons.firstMatch.tap()
        let test = app.buttons["Verbindung testen"]
        reach(test)
        test.tap()
        XCTAssertTrue(text("EMS erreichbar").waitForExistence(timeout: 20))
        shot("verbindung")
    }

    func testDemoIsReadOnly() {
        launch(login("demo"))
        XCTAssertTrue(text("Demo – nur Ansicht").waitForExistence(timeout: 20))
        let car = element("vehicle.demo-vehicle-elroq")
        reach(car)
        shot("demo")
        car.tap()
        XCTAssertTrue(text("Demo – nur Ansicht").waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Laden freigeben"].exists)
        XCTAssertFalse(app.buttons["Laden stoppen"].exists)
        shot("demo-fahrzeug")
    }

    // MARK: Hilfen

    private func text(_ part: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
    }

    /// Zeilen mit Link meldet watchOS je nach Version als Knopf oder Zelle.
    private func element(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    /// In den mittleren Teil des Bildschirms scrollen. Listen legen Zeilen erst dabei an, und app.swipeUp() springt
    /// auf der Uhr über mehrere Zeilen hinweg.
    private func reach(_ element: XCUIElement) {
        _ = element.waitForExistence(timeout: 5)
        let height = app.frame.height
        var ok = false
        for _ in 0..<15 {
            let y = element.exists ? element.frame.midY / height : 1
            ok = (0.3...0.88).contains(y) && element.isHittable
            if ok { break }
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
            let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: y < 0.3 ? 0.85 : 0.35))
            from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.2)
        }
        if !ok { shot("fehler") }
        XCTAssertTrue(ok, "\(element) nicht erreichbar, zu sehen: \(tree())")
    }

    /// Elemente mit Kennung oder Text in einer Zeile, damit sie im CI-Protokoll stehen bleiben.
    private func tree() -> String {
        app.debugDescription.split(separator: "\n").filter { $0.contains("label: ") || $0.contains("identifier: ") }
            .map { $0.trimmingCharacters(in: .whitespaces) }.joined(separator: " | ")
    }

    private func shot(_ name: String) {
        Thread.sleep(forTimeInterval: 1)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "uhr-" + name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
