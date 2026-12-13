import XCTest

class VueloUITestCase: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    /// Launches on the test storage, starting from `seed`.
    func launch(_ seed: String = "fresh", biometry: Bool = false, biometrySucceeds: Bool = true, keepState: Bool = false, backend: String = "placeholder") {
        app.launchArguments = [
            "-uiTesting", "YES",
            "-uiTestSeed", seed,
            "-uiTestBiometry", biometry ? "faceID" : "none",
            "-uiTestBiometrySucceeds", biometrySucceeds ? "YES" : "NO",
            "-uiTestKeepState", keepState ? "YES" : "NO",
            "-uiTestBackend", backend,
        ]
        app.launch()
    }

    func expect(_ element: XCUIElement, _ message: String = "", file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 10), message.isEmpty ? "Missing \(element)" : message, file: file, line: line)
    }

    func expectText(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
        expect(app.staticTexts[text].firstMatch, file: file, line: line)
    }

    /// Waits for the screen's own key, not one sliding away.
    func typePIN(_ digits: String) {
        for digit in digits {
            let key = app.buttons[String(digit)].firstMatch
            expect(key)
            key.tap()
        }
    }

    func type(_ text: String, into field: XCUIElement) {
        expect(field)
        field.tap()
        field.typeText(text)
    }

    /// iOS may offer to save the password after signing in. It covers the next screen.
    func dismissSavePasswordPrompt() {
        let notNow = app.buttons["Not Now"]
        // The sheet can be slow to arrive, and it would swallow the taps meant for the next screen.
        if notNow.waitForExistence(timeout: 10) {
            // A tap made while the sheet is still sliding in can be ignored, so try again.
            for _ in 0..<3 where notNow.exists {
                notNow.tap()
                if notNow.waitForNonExistence(timeout: 3) { break }
            }
            XCTAssertFalse(notNow.exists)
        }
    }

    func openSignUp(backend: String = "placeholder") {
        launch("signedOut", backend: backend)
        // The screen may still be sliding in, where it can't be tapped.
        let start = app.buttons["Continue with email"]
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isHittable == true"), object: start)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 10), .completed, "Continue with email can't be tapped")
        start.tap()
        expectText("Your tickets will be waiting.")
    }
}
