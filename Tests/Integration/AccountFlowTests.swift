import Foundation
import Testing
@testable import vuelo

/// Real view models, session, saved settings and Keychain. Only the backend,
/// Face ID and the clock are stood in for.
struct AccountFlowTests {
    let fixture = Fixture(
        pin: KeychainPINService(service: "vuelo.tests.flow." + UUID().uuidString),
        biometry: .faceID
    )

    private func signUp() async {
        OnboardingViewModel(session: fixture.session).finish()
        let viewModel = SignUpViewModel(services: fixture.services)
        viewModel.name = "Sam"
        viewModel.email = "sam@example.com"
        viewModel.password = "longenough"
        await viewModel.submit()
    }

    private func choosePIN(_ digits: String) {
        let viewModel = PINSetupViewModel(session: fixture.session)
        viewModel.type(digits)
        viewModel.type(digits)
    }

    @Test func newUserGetsInAndStaysSignedInButLocked() async {
        await signUp()
        choosePIN("482913")
        await EnableBiometricsViewModel(kind: .faceID, services: fixture.services).enable()
        #expect(fixture.session.stage == .ready)

        fixture.relaunch()
        #expect(fixture.session.stage == .locked)
        fixture.unlockViewModel().type("482913")
        #expect(fixture.session.stage == .ready)
    }

    @Test func quittingDoesNotResetTheLockout() async {
        await signUp()
        choosePIN("482913")
        EnableBiometricsViewModel(kind: .faceID, services: fixture.services).skip()
        fixture.session.lock()
        let first = fixture.unlockViewModel()
        first.type("000000")
        first.type("000000")

        fixture.relaunch()
        fixture.unlockViewModel().type("000000")
        fixture.relaunch()
        let viewModel = fixture.unlockViewModel()
        #expect(viewModel.isLockedOut)
        viewModel.type("482913")
        #expect(fixture.session.stage == .locked)

        fixture.clock.advance(SessionService.lockoutDuration)
        viewModel.refreshLockout()
        viewModel.type("482913")
        #expect(fixture.session.stage == .ready)
    }

    @Test func forgotPINLeadsThroughSignInToANewPIN() async {
        await signUp()
        choosePIN("482913")
        fixture.session.lock()
        fixture.unlockViewModel().signInAgain()

        fixture.relaunch()
        #expect(fixture.session.stage == .signedOut)
        let signIn = SignInViewModel(services: fixture.services)
        signIn.email = "sam@example.com"
        signIn.password = "longenough"
        await signIn.submit()
        #expect(fixture.session.stage == .createPIN)

        choosePIN("135790")
        fixture.session.lock()
        #expect(fixture.session.submitPIN("482913") != .correct)
        #expect(fixture.session.submitPIN("135790") == .correct)
    }

    @Test func aFailedSignUpLeavesNothingBehind() async {
        fixture.auth.fails = true
        await signUp()
        fixture.relaunch()
        #expect(fixture.session.stage == .signedOut)
    }
}
