import XCTest

class VueloUITestCase: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    /// Launches on the test storage, starting from `seed`.
    func launch(_ seed: String = "fresh", biometry: Bool = false, biometrySucceeds: Bool = true, keepState: Bool = false) {
        app.launchArguments = [
            "-uiTesting", "YES",
            "-uiTestSeed", seed,
            "-uiTestBiometry", biometry ? "faceID" : "none",
            "-uiTestBiometrySucceeds", biometrySucceeds ? "YES" : "NO",
            "-uiTestKeepState", keepState ? "YES" : "NO",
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
            notNow.tap()
            XCTAssertTrue(notNow.waitForNonExistence(timeout: 5))
        }
    }

    func openSignUp() {
        launch("signedOut")
        app.buttons["Continue with email"].tap()
        expectText("Your tickets will be waiting.")
    }
}
