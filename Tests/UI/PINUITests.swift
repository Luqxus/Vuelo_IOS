import XCTest

final class PINSetupUITests: VueloUITestCase {
    private func signIn(biometry: Bool = false) {
        launch("signedOut", biometry: biometry)
        app.buttons["Continue with email"].tap()
        app.buttons["Sign in"].tap()
        expectText("Sign in to see your next flight.")
        type("sam@example.com", into: app.textFields["Email"])
        type("secret\n", into: app.secureTextFields["Password"])
        app.buttons["Sign in"].firstMatch.tap()
        dismissSavePasswordPrompt()
        expectText("Create your PIN")
    }

    func testMismatchThenMatch() {
        signIn()
        typePIN("123456")
        expectText("Confirm your PIN")
        typePIN("654321")
        expectText("PINs do not match. Try again.")
        typePIN("123456")
        expectText("YOUR BOARD IS CLEAR")
    }

    func testBackStartsThePINOver() {
        signIn()
        typePIN("123456")
        expectText("Confirm your PIN")
        app.navigationBars.buttons.firstMatch.tap()
        // A key tapped while the old screen is still sliding away can be lost.
        XCTAssertTrue(app.staticTexts["Confirm your PIN"].waitForNonExistence(timeout: 5))
        expectText("Create your PIN")
        typePIN("222222")
        expectText("Confirm your PIN")
        typePIN("222222")
        expectText("YOUR BOARD IS CLEAR")
    }

    func testEnablingFaceID() {
        signIn(biometry: true)
        typePIN("123456")
        expectText("Confirm your PIN")
        typePIN("123456")
        app.buttons["Enable Face ID"].tap()
        expectText("YOUR BOARD IS CLEAR")
    }
}

final class UnlockUITests: VueloUITestCase {
    func testWrongThenRightPIN() {
        launch("locked")
        expectText("Welcome back")
        typePIN("000000")
        expectText("Wrong PIN. 2 attempts left.")
        typePIN("123456")
        expectText("YOUR BOARD IS CLEAR")
    }

    func testThreeWrongPINsLockTheKeypadEvenAfterRelaunch() {
        launch("locked")
        for _ in 0..<3 { typePIN("000000") }
        expectText("Too many attempts")
        XCTAssertFalse(app.buttons["1"].isEnabled)

        app.terminate()
        launch(keepState: true)
        expectText("Too many attempts")
        XCTAssertFalse(app.buttons["1"].isEnabled)
    }

    func testFaceIDUnlocksByItself() {
        launch("locked", biometry: true)
        expectText("YOUR BOARD IS CLEAR")
    }

    func testFailedFaceIDLeavesThePINAndTheKey() {
        launch("locked", biometry: true, biometrySucceeds: false)
        expect(app.buttons["Unlock with Face ID"])
        typePIN("123456")
        expectText("YOUR BOARD IS CLEAR")
    }

    func testGoingToTheBackgroundLocks() {
        launch("locked")
        typePIN("123456")
        expectText("YOUR BOARD IS CLEAR")
        XCUIDevice.shared.press(.home)
        app.activate()
        expectText("Welcome back")
        XCTAssertFalse(app.staticTexts["Hello, vuelo!"].exists)
    }

    func testForgotPINCanBeCancelled() {
        launch("locked")
        app.buttons["Forgot PIN?"].tap()
        expectText("Forgot your PIN?")
        app.buttons["Back to unlock"].tap()
        expectText("Welcome back")
    }

    func testForgotPINGoesToSignIn() {
        launch("locked")
        app.buttons["Forgot PIN?"].tap()
        app.buttons["Sign in again"].tap()
        expectText("Sign in to see your next flight.")
    }
}
