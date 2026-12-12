import Foundation
import Testing
@testable import vuelo

struct SessionServiceTests {
    let fixture = Fixture(biometry: .faceID)
    var session: SessionService { fixture.session }

    @Test func startsAtOnboarding() {
        #expect(session.stage == .onboarding)
    }

    @Test func signingInAlwaysAsksForANewPIN() throws {
        try fixture.setUpAccount(biometricsOn: true)
        session.completeSignIn()
        #expect(session.stage == .createPIN && !session.biometricsEnabled)
        #expect(!fixture.pin.matches("123456"))
    }

    @Test func lockingBeforeThereIsAPINDoesNotTrapTheUser() {
        session.finishOnboarding()
        session.completeSignIn()
        session.lock()
        #expect(session.stage == .createPIN)
    }

    @Test func leavingDuringTheBiometricsOfferLocksFirst() throws {
        session.finishOnboarding()
        session.completeSignIn()
        try session.savePIN("123456")
        session.lock()
        #expect(session.stage == .locked)
        #expect(session.submitPIN("123456") == .correct && session.stage == .offerBiometrics)
    }

    @Test func biometricsCannotUnlockWhenTurnedOff() throws {
        try fixture.setUpAccount(biometricsOn: false)
        session.lock()
        session.unlockWithBiometrics()
        #expect(session.stage == .locked)
    }

    @Test func movingTheClockBackCannotStretchALockout() throws {
        try fixture.setUpAccount()
        session.lock()
        for _ in 0..<3 { _ = session.submitPIN("000000") }
        fixture.clock.advance(-24 * 60 * 60)
        let end = try #require(session.lockoutEnd)
        #expect(end.timeIntervalSince(fixture.clock.date) <= SessionService.lockoutDuration)
    }

    @Test func forgotPINThrowsThePINAwayAndSignsOut() throws {
        try fixture.setUpAccount()
        session.requireSignIn()
        #expect(session.stage == .signedOut && session.isReauthenticating)
        #expect(!fixture.pin.matches("123456"))
        #expect(AuthFlowViewModel(services: fixture.services).path == [.signIn])

        session.completeSignIn()
        #expect(!session.isReauthenticating)
    }
}

struct RootViewModelTests {
    @Test func followsTheSession() {
        let fixture = Fixture()
        let viewModel = RootViewModel(services: fixture.services)
        #expect(viewModel.stage == .onboarding)
        viewModel.onboarding().finish()
        #expect(viewModel.stage == .signedOut)
    }
}
