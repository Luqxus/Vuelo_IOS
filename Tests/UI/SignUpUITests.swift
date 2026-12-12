import XCTest

final class OnboardingUITests: VueloUITestCase {
    func testNextWalksThroughEveryPageToWelcome() {
        launch()
        expectText("Every ticket,\none place")
        app.buttons["Next"].tap()
        expectText("Never miss\nyour gate")
        app.buttons["Next"].tap()
        expectText("Nerd out\nmid-flight")
        app.buttons["Start"].tap()
        expect(app.buttons["Continue with email"])
    }

    func testSkipGoesToWelcomeAndIsRemembered() {
        launch()
        app.buttons["Skip"].tap()
        expect(app.buttons["Continue with email"])
        app.terminate()
        launch(keepState: true)
        expect(app.buttons["Continue with email"])
    }

    func testSwipingTheArtworkChangesPage() {
        launch()
        expectText("Every ticket,\none place")
        app.scrollViews.firstMatch.swipeLeft()
        expectText("Never miss\nyour gate")
    }
}

final class SignUpUITests: VueloUITestCase {
    /// Regression: iOS's strong password sheet used to take over after one character.
    func testPasswordCanBeTypedBeforeAnyOtherField() {
        openSignUp()
        let field = app.secureTextFields["Password"]
        field.tap()
        for character in "abcdefgh" {
            app.typeText(String(character))
        }
        XCTAssertEqual((field.value as? String)?.count, 8)
    }

    func testSubmittingAnEmptyFormExplainsWhatIsMissing() {
        openSignUp()
        app.buttons["Create account"].tap()
        expectText("Enter your name.")
        expectText("Enter a valid email address.")
        expectText("Use at least 8 characters.")
    }

    func testSignUpThroughToHome() {
        openSignUp()
        type("Sam", into: app.textFields["Full name"])
        type("sam@example.com", into: app.textFields["Email"])
        type("longenough\n", into: app.secureTextFields["Password"])
        app.buttons["Create account"].tap()
        dismissSavePasswordPrompt()

        expectText("Create your PIN")
        typePIN("123456")
        expectText("Confirm your PIN")
        typePIN("123456")
        expect(app.navigationBars["Wallet"])
    }

    func testSwitchingToSignInAndBack() {
        openSignUp()
        app.buttons["Sign in"].tap()
        expectText("Sign in to see your next flight.")
        app.buttons["Create an account"].tap()
        expectText("Your tickets will be waiting.")
        app.navigationBars.buttons.firstMatch.tap()
        expect(app.buttons["Continue with email"])
    }

    func testTermsOpenInASheet() {
        openSignUp()
        app.buttons["By continuing you agree to our Terms and Privacy Policy."].tap()
        expectText("Terms and privacy")
        app.buttons["Close"].tap()
        expectText("Your tickets will be waiting.")
    }

    func testForgotPasswordSendsALink() {
        openSignUp()
        app.buttons["Sign in"].tap()
        app.buttons["Forgot password?"].tap()
        expectText("Forgot password")
        // The sign in screen behind the sheet has an Email field too.
        let email = app.textFields.matching(identifier: "Email").element(boundBy: 1)
        type("sam@example.com", into: email)
        app.buttons["Send reset link"].tap()
        expectText("Check your email")
        app.buttons["Back to sign in"].tap()
        expectText("Sign in to see your next flight.")
    }
}
