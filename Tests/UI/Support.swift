import XCTest

class VueloUITestCase: XCTestCase {
    /// An old FlySafair boarding pass, Johannesburg (Lanseria) to Cape Town. Personal, so it is not in the
    /// repository: tests that need it are skipped without it.
    static func boardingPass() throws -> String {
        let path = URL(filePath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "Fixtures/flysafair-boarding-pass.png").path
        try XCTSkipUnless(FileManager.default.fileExists(atPath: path), "The pass is not in the repository")
        return path
    }

    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    /// The password of every end-to-end account, from the file `scripts/create-e2e-password.py` writes.
    func endToEndPassword() throws -> String {
        let file = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: ".e2e-password")
        let password = (try? String(contentsOf: file, encoding: .utf8))?.trimmingCharacters(in: .whitespacesAndNewlines)
        return try XCTUnwrap(password?.isEmpty == false ? password : nil,
                             "Run python3 scripts/create-e2e-password.py first")
    }

    /// Launches on the test storage, starting from `seed`.
    func launch(_ seed: String = "fresh", biometry: Bool = false, biometrySucceeds: Bool = true, keepState: Bool = false, backend: String = "placeholder", passes: String = "none", upload: String = "none", flights: String = "none") {
        // The tests find things by their English text, whatever the Simulator speaks.
        app.launchArguments = [
            "-AppleLanguages", "(en)",
            "-AppleLocale", "en_US",
            "-uiTesting", "YES",
            "-uiTestSeed", seed,
            "-uiTestBiometry", biometry ? "faceID" : "none",
            "-uiTestBiometrySucceeds", biometrySucceeds ? "YES" : "NO",
            "-uiTestKeepState", keepState ? "YES" : "NO",
            "-uiTestBackend", backend,
            "-uiTestPasses", passes,
            "-uiTestUpload", upload,
            "-uiTestFlights", flights,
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

    /// From Home: uploads the launch's picture, enters the times and saves.
    func addSampleFlight() {
        app.buttons["Add flight"].tap()
        app.buttons["Upload pass"].tap()
        expectText("Pass read. Fill in what is marked in coral.")
        enterTime("0845", into: "Departs")
        enterTime("1100", into: "Arrives")
        let save = app.buttons["Save flight"]
        for _ in 0..<4 where !save.isHittable { app.swipeUp() }
        save.tap()
    }

    private func enterTime(_ digits: String, into label: String) {
        let field = app.textFields[label]
        expect(field)
        for _ in 0..<4 where !field.isHittable { app.swipeUp() }
        type(digits, into: field)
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
