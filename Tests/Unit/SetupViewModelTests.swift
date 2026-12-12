import Testing
@testable import vuelo

struct OnboardingViewModelTests {
    let fixture = Fixture()

    @Test func stopsAtTheFirstPage() {
        let viewModel = OnboardingViewModel(session: fixture.session)
        viewModel.move(by: -1)
        #expect(viewModel.page == .tickets)
    }

    @Test func advancesThroughEveryPageThenFinishes() {
        let viewModel = OnboardingViewModel(session: fixture.session)
        viewModel.advance()
        #expect(viewModel.page == .gate)
        viewModel.advance()
        #expect(viewModel.page == .nerd && fixture.session.stage == .onboarding)
        viewModel.advance()
        #expect(fixture.session.stage == .signedOut)
    }

    @Test func skipFinishes() {
        OnboardingViewModel(session: fixture.session).finish()
        #expect(fixture.session.stage == .signedOut)
    }
}

struct PINSetupViewModelTests {
    let pin = FakePINService()
    let fixture: Fixture
    let viewModel: PINSetupViewModel

    init() {
        fixture = Fixture(pin: pin)
        fixture.session.finishOnboarding()
        fixture.session.completeSignIn()
        viewModel = PINSetupViewModel(session: fixture.session)
    }

    @Test func fiveDigitsDoNothing() {
        viewModel.type("12345")
        #expect(!viewModel.confirming && viewModel.entry == "12345" && pin.pin == nil)
    }

    @Test func matchingPINIsSaved() {
        viewModel.type("123456")
        #expect(viewModel.confirming && viewModel.entry.isEmpty)
        viewModel.type("123456")
        #expect(pin.pin == "123456" && fixture.session.stage == .ready)
    }

    @Test func mismatchSavesNothingAndKeepsAskingForTheFirstPIN() {
        viewModel.type("123456")
        viewModel.type("654321")
        #expect(viewModel.errorMessage != nil && pin.pin == nil)
        viewModel.type("123456")
        #expect(pin.pin == "123456")
    }

    @Test func goingBackForgetsTheFirstPIN() {
        viewModel.type("111111")
        viewModel.startOver()
        viewModel.type("222222")
        viewModel.type("222222")
        #expect(pin.pin == "222222")
    }

    @Test func deleteOnAnEmptyEntryIsSafe() {
        viewModel.deleteLast()
        #expect(viewModel.entry.isEmpty)
    }

    @Test func saveFailureIsReportedAndCanBeRetried() {
        pin.failsToSave = true
        viewModel.type("123456")
        viewModel.type("123456")
        #expect(viewModel.errorMessage != nil && fixture.session.stage == .createPIN)
        pin.failsToSave = false
        viewModel.type("123456")
        #expect(fixture.session.stage == .ready)
    }
}

struct EnableBiometricsViewModelTests {
    let fixture = Fixture(biometry: .faceID)

    private func offer() throws -> EnableBiometricsViewModel {
        fixture.session.finishOnboarding()
        fixture.session.completeSignIn()
        try fixture.session.savePIN("123456")
        return EnableBiometricsViewModel(kind: .faceID, services: fixture.services)
    }

    @Test func enablingNeedsASuccessfulScan() async throws {
        let viewModel = try offer()
        fixture.biometrics.succeeds = false
        await viewModel.enable()
        #expect(fixture.session.stage == .offerBiometrics && !fixture.session.biometricsEnabled)

        fixture.biometrics.succeeds = true
        await viewModel.enable()
        #expect(fixture.session.stage == .ready && fixture.session.biometricsEnabled)
    }

    @Test func notNowLeavesItOff() throws {
        try offer().skip()
        #expect(fixture.session.stage == .ready && !fixture.session.biometricsEnabled)
    }
}
