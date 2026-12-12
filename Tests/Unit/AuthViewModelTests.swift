import AuthenticationServices
import Testing
@testable import vuelo

/// Waits for a condition that another task is about to make true.
private func waitUntil(_ condition: () -> Bool) async {
    while !condition() { await Task.yield() }
}

struct SignUpViewModelTests {
    let fixture = Fixture()

    private func filled() -> SignUpViewModel {
        let viewModel = SignUpViewModel(services: fixture.services)
        viewModel.name = "Sam"
        viewModel.email = "sam@example.com"
        viewModel.password = "longenough"
        return viewModel
    }

    @Test func showsNoErrorsBeforeTheFirstSubmit() {
        let viewModel = SignUpViewModel(services: fixture.services)
        #expect(viewModel.nameError == nil && viewModel.emailError == nil && viewModel.passwordError == nil)
    }

    @Test func emptyFormSendsNothing() async {
        let viewModel = SignUpViewModel(services: fixture.services)
        await viewModel.submit()
        #expect(fixture.auth.calls.isEmpty)
        #expect(viewModel.nameError != nil && viewModel.emailError != nil && viewModel.passwordError != nil)
    }

    @Test func successSignsIn() async {
        fixture.session.finishOnboarding()
        await filled().submit()
        #expect(fixture.session.stage == .createPIN)
    }

    @Test func stripsSpacesTheKeyboardAdds() async {
        let viewModel = filled()
        viewModel.name = "  Sam "
        viewModel.email = " sam@example.com "
        await viewModel.submit()
        #expect(fixture.auth.calls == [.signUp(name: "Sam", email: "sam@example.com", password: "longenough")])
    }

    @Test func keepsSpacesInThePassword() async {
        let viewModel = filled()
        viewModel.password = " pass word "
        await viewModel.submit()
        #expect(fixture.auth.calls == [.signUp(name: "Sam", email: "sam@example.com", password: " pass word ")])
    }

    @Test func failureShowsAMessageAndAllowsRetry() async {
        fixture.session.finishOnboarding()
        fixture.auth.fails = true
        let viewModel = filled()
        await viewModel.submit()
        #expect(viewModel.errorMessage != nil && !viewModel.isWorking)
        #expect(fixture.session.stage == .signedOut)

        fixture.auth.fails = false
        await viewModel.submit()
        #expect(viewModel.errorMessage == nil && fixture.session.stage == .createPIN)
    }

    @Test func doubleTapCreatesOneAccount() async {
        fixture.auth.holds = true
        let viewModel = filled()
        let first = Task { await viewModel.submit() }
        await waitUntil { viewModel.isWorking }
        await viewModel.submit()
        fixture.auth.release()
        await first.value
        #expect(fixture.auth.calls.count == 1)
    }
}

struct SignInViewModelTests {
    let fixture = Fixture()

    @Test func needsAPasswordOfAnyLength() async {
        let viewModel = SignInViewModel(services: fixture.services)
        viewModel.email = "sam@example.com"
        await viewModel.submit()
        #expect(viewModel.passwordError != nil && fixture.auth.calls.isEmpty)

        viewModel.password = "x"
        await viewModel.submit()
        #expect(fixture.auth.calls == [.signIn(email: "sam@example.com", password: "x")])
    }

    @Test func stripsSpacesAroundTheEmail() async {
        let viewModel = SignInViewModel(services: fixture.services)
        viewModel.email = "sam@example.com "
        viewModel.password = "secret"
        await viewModel.submit()
        #expect(fixture.auth.calls == [.signIn(email: "sam@example.com", password: "secret")])
    }

    @Test func failureStaysSignedOut() async {
        fixture.session.finishOnboarding()
        fixture.auth.fails = true
        let viewModel = SignInViewModel(services: fixture.services)
        viewModel.email = "sam@example.com"
        viewModel.password = "wrong"
        await viewModel.submit()
        #expect(viewModel.errorMessage != nil && fixture.session.stage == .signedOut)
    }

    @Test func resetSheetStartsWithTheTypedEmail() {
        let viewModel = SignInViewModel(services: fixture.services)
        viewModel.email = "sam@example.com"
        #expect(viewModel.forgotPassword().email == "sam@example.com")
    }
}

struct ForgotPasswordViewModelTests {
    let auth = FakeAuthService()

    @Test func badEmailSendsNothing() async {
        let viewModel = ForgotPasswordViewModel(email: "nope", auth: auth)
        await viewModel.submit()
        #expect(!viewModel.sent && viewModel.emailError != nil && auth.calls.isEmpty)
    }

    @Test func sendsTheTrimmedEmail() async {
        let viewModel = ForgotPasswordViewModel(email: " sam@example.com ", auth: auth)
        await viewModel.submit()
        #expect(viewModel.sent)
        #expect(auth.calls == [.passwordReset(email: "sam@example.com")])
    }

    @Test func failureDoesNotClaimItWasSent() async {
        auth.fails = true
        let viewModel = ForgotPasswordViewModel(email: "sam@example.com", auth: auth)
        await viewModel.submit()
        #expect(!viewModel.sent && viewModel.errorMessage != nil)
    }

    @Test func doubleTapSendsOneEmail() async {
        auth.holds = true
        let viewModel = ForgotPasswordViewModel(email: "sam@example.com", auth: auth)
        let first = Task { await viewModel.submit() }
        await waitUntil { !auth.calls.isEmpty }
        let second = Task { await viewModel.submit() }
        for _ in 0..<20 { await Task.yield() }
        auth.release()
        await first.value
        await second.value
        #expect(auth.calls.count == 1)
    }
}

/// A successful Apple authorization can't be constructed in a test, so only failures are covered.
struct AppleSignInTests {
    let fixture = Fixture()

    @Test func cancellingIsSilent() async {
        let viewModel = WelcomeViewModel(services: fixture.services)
        await viewModel.handleAppleSignIn(.failure(ASAuthorizationError(.canceled)))
        #expect(viewModel.errorMessage == nil && fixture.auth.calls.isEmpty)
    }

    @Test func otherFailuresShowAMessage() async {
        let viewModel = WelcomeViewModel(services: fixture.services)
        await viewModel.handleAppleSignIn(.failure(ASAuthorizationError(.failed)))
        #expect(viewModel.errorMessage != nil)
    }
}

struct AuthRouteTests {
    @Test func pushesANewRoute() {
        var path: [AuthRoute] = [.signUp]
        path.show(.signIn)
        #expect(path == [.signUp, .signIn])
    }

    @Test func popsBackToAnEarlierRouteSoItNeverStacksUp() {
        var path: [AuthRoute] = [.signUp, .signIn]
        for _ in 0..<5 {
            path.show(.signUp)
            path.show(.signIn)
        }
        #expect(path == [.signUp, .signIn])
    }
}
