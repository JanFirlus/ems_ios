import XCTest

/// Konto → Apple Watch → Verbinden mit gekoppelten Simulatoren. Die Uhren-App muss dort offen sein (watch.yml).
final class PairingTests: XCTestCase {
    func testConnectWatch() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()
        // Demo: Anmeldung ohne Eingaben, die Uhr bekommt dieselbe
        let demo = app.buttons["login.demo"]
        XCTAssertTrue(demo.waitForExistence(timeout: 20))
        demo.tap()
        let connect = app.buttons["watch.connect"]
        var found = false
        // Nach der Installation dauert es, bis das iPhone die App auf der Uhr kennt
        for _ in 0..<4 where !found {
            let account = app.tabBars.buttons["Konto"]
            XCTAssertTrue(account.waitForExistence(timeout: 20))
            account.tap()
            found = connect.waitForExistence(timeout: 30)
            if !found {
                app.terminate()
                app.launch()
            }
        }
        for _ in 0..<12 where found && !connect.isHittable { app.swipeUp(velocity: .slow) }
        shot("iphone-konto")
        XCTAssertTrue(found, "Keine gekoppelte Uhr mit App gefunden")
        let done = app.staticTexts["Apple Watch ist verbunden"]
        // Die Uhren-App braucht im Simulator evtl. einen Moment, bis sie erreichbar ist
        for _ in 0..<6 where !done.exists {
            connect.tap()
            _ = done.waitForExistence(timeout: 10)
        }
        shot("iphone-verbunden")
        XCTAssertTrue(done.exists, "Uhr hat die Anmeldung nicht bestätigt")
    }

    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
