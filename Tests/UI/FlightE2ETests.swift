import XCTest

/// Flights against the real Appwrite project, which needs the `tickets` table. Each run leaves two
/// accounts and one row behind, so these are skipped unless asked for. See `docs/appwrite.md`.
final class FlightE2ETests: VueloUITestCase {
    override func setUpWithError() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["E2E"] == "1", "Set TEST_RUNNER_E2E=1 to run")
    }

    func testAFlightIsKeptInTheAccountAndOnlyThere() throws {
        let password = try endToEndPassword()
        let boardingPass = try Self.boardingPass()
        let owner = newAccount(password)
        XCTContext.runActivity(named: "A new flight is uploaded") { _ in
            relaunch(upload: boardingPass)
            addSampleFlight()
            waitForBackup()
        }
        XCTContext.runActivity(named: "It comes back to a phone that has nothing") { _ in
            relaunch(passes: "wipe")
            XCTAssertTrue(app.buttons["pass-FA351"].waitForExistence(timeout: 30), "The flight was not fetched")
        }
        XCTContext.runActivity(named: "Another account can't see it") { _ in
            _ = newAccount(password)
            XCTAssertFalse(app.buttons["pass-FA351"].waitForExistence(timeout: 10))
        }
        XCTContext.runActivity(named: "Its owner still can") { _ in
            signIn(owner)
            XCTAssertTrue(app.buttons["pass-FA351"].waitForExistence(timeout: 30), "The flight was lost")
        }
    }

    private typealias Account = (email: String, password: String)

    /// Signs up and arrives at Home.
    private func newAccount(_ password: String) -> Account {
        let account: Account = (
            "e2e-" + UUID().uuidString.lowercased().replacingOccurrences(of: "-", with: "") + "@example.com",
            password
        )
        print("E2E account: \(account.email)")
        openEmailSignUp()
        type("End To End", into: app.textFields["Full name"])
        type(account.email, into: app.textFields["Email"])
        type(account.password + "\n", into: app.secureTextFields["Password"])
        app.buttons["Create account"].tap()
        choosePIN()
        return account
    }

    private func signIn(_ account: Account) {
        openEmailSignUp()
        app.buttons["Sign in"].tap()
        expectText("Sign in to see your next flight.")
        type(account.email, into: app.textFields["Email"])
        type(account.password + "\n", into: app.secureTextFields["Password"])
        app.buttons["Sign in"].firstMatch.tap()
        choosePIN()
    }

    /// Signed out as far as the app knows, with whatever passes the phone had.
    private func openEmailSignUp() {
        app.terminate()
        openSignUp(backend: "appwrite")
    }

    private func choosePIN() {
        XCTAssertTrue(app.staticTexts["Create your PIN"].waitForExistence(timeout: 30))
        dismissSavePasswordPrompt()
        typePIN("123456")
        expectText("Confirm your PIN")
        typePIN("123456")
        XCTAssertTrue(app.buttons["Add flight"].waitForExistence(timeout: 10))
    }

    private func relaunch(passes: String = "none", upload: String = "none") {
        app.terminate()
        launch(keepState: true, backend: "appwrite", passes: passes, upload: upload)
        typePIN("123456")
        XCTAssertTrue(app.buttons["Add flight"].waitForExistence(timeout: 10))
    }

    private func waitForBackup() {
        let backedUp = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value == 'backed up'"), object: app.staticTexts["passCount"])
        XCTAssertEqual(XCTWaiter.wait(for: [backedUp], timeout: 30), .completed,
                       "The flight was not uploaded. Does the tickets table exist?")
    }
}
