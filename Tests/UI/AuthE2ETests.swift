import XCTest

/// Sign up and sign in against the real Appwrite project. Each full run leaves one account behind
/// (`e2e-…@example.com`), so these are skipped unless asked for. See `docs/appwrite.md`.
final class AuthE2ETests: VueloUITestCase {
    private static let network: TimeInterval = 30

    override func setUpWithError() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["E2E"] == "1", "Set TEST_RUNNER_E2E=1 to run")
    }

    /// The placeholder would let anyone in, so this also proves the real service is in use.
    func testAnUnknownAccountCannotSignIn() {
        signIn(email: newEmail(), password: "not-a-real-password")
        expectServer("We couldn't sign you in. Check your details and try again.")
    }

    func testAnAccountFromSignUpToForgottenPIN() throws {
        let email = newEmail()
        let password = try endToEndPassword()
        print("E2E account: \(email)")

        XCTContext.runActivity(named: "Sign up") { _ in
            signUp(email: email, password: password)
            choosePIN()
        }
        XCTContext.runActivity(named: "The email can't be registered twice") { _ in
            signUp(email: email, password: password)
            expectServer("An account with this email already exists. Sign in instead.")
        }
        XCTContext.runActivity(named: "The wrong password is refused") { _ in
            signIn(email: email, password: "wrong-" + password)
            expectServer("We couldn't sign you in. Check your details and try again.")
        }
        XCTContext.runActivity(named: "The right password gets in") { _ in
            signIn(email: email, password: password)
            choosePIN()
        }
        XCTContext.runActivity(named: "Forgot PIN signs in again while the old session is open") { _ in
            launch(keepState: true, backend: "appwrite")
            app.buttons["Forgot PIN?"].tap()
            app.buttons["Sign in again"].tap()
            expectText("Sign in to see your next flight.")
            fillSignIn(email: email, password: password)
            choosePIN()
        }
    }

    private func newEmail() -> String {
        "e2e-" + UUID().uuidString.lowercased().replacingOccurrences(of: "-", with: "") + "@example.com"
    }

    private func openEmailSignUp() {
        app.terminate()
        openSignUp(backend: "appwrite")
    }

    private func signUp(email: String, password: String) {
        openEmailSignUp()
        type("End To End", into: app.textFields["Full name"])
        type(email, into: app.textFields["Email"])
        type(password + "\n", into: app.secureTextFields["Password"])
        app.buttons["Create account"].tap()
    }

    private func signIn(email: String, password: String) {
        openEmailSignUp()
        app.buttons["Sign in"].tap()
        expectText("Sign in to see your next flight.")
        fillSignIn(email: email, password: password)
    }

    private func fillSignIn(email: String, password: String) {
        type(email, into: app.textFields["Email"])
        type(password + "\n", into: app.secureTextFields["Password"])
        app.buttons["Sign in"].firstMatch.tap()
    }

    /// Signing in ends at PIN setup; finish it and arrive at Home.
    private func choosePIN() {
        expectServer("Create your PIN")
        dismissSavePasswordPrompt()
        typePIN("123456")
        expectText("Confirm your PIN")
        typePIN("123456")
        expectText("YOUR BOARD IS CLEAR")
    }

    private func expectServer(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.staticTexts[text].waitForExistence(timeout: Self.network), "Missing \"\(text)\"", file: file, line: line)
    }
}
