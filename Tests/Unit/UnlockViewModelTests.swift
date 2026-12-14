import Foundation
import Testing
@testable import vuelo

struct UnlockViewModelTests {
    let fixture = Fixture(biometry: .faceID)

    init() throws {
        try fixture.setUpAccount(biometricsOn: true)
        fixture.session.lock()
    }

    @Test func rightPINUnlocks() {
        fixture.unlockViewModel().type("123456")
        #expect(fixture.session.stage == .ready)
    }

    @Test func wrongPINCountsDown() {
        let viewModel = fixture.unlockViewModel()
        viewModel.type("000000")
        #expect(english(viewModel.errorMessage) == "Wrong PIN. 2 attempts left.")
        viewModel.type("000000")
        #expect(english(viewModel.errorMessage) == "Wrong PIN. 1 attempt left.")
        #expect(fixture.session.stage == .locked)
    }

    @Test func thirdWrongPINLocksOutEverything() async {
        let viewModel = fixture.unlockViewModel()
        for _ in 0..<3 { viewModel.type("000000") }
        #expect(viewModel.isLockedOut && viewModel.title == "Too many attempts")
        #expect(english(viewModel.subtitle) == "Try again in 05:00." && viewModel.filledDots == 6)

        viewModel.type("123456")
        viewModel.deleteLast()
        await viewModel.unlockWithBiometrics()
        #expect(fixture.session.stage == .locked && fixture.biometrics.prompts == 0)
    }

    @Test func lockoutEndsExactlyOnTime() {
        let viewModel = fixture.unlockViewModel()
        for _ in 0..<3 { viewModel.type("000000") }
        fixture.clock.advance(299)
        viewModel.refreshLockout()
        #expect(english(viewModel.subtitle) == "Try again in 00:01.")
        fixture.clock.advance(1)
        viewModel.refreshLockout()
        #expect(!viewModel.isLockedOut && viewModel.entry.isEmpty && viewModel.message == nil)
    }

    @Test func asksForBiometricsOnlyOnceByItself() async {
        fixture.biometrics.succeeds = false
        let viewModel = fixture.unlockViewModel()
        await viewModel.promptOnce()
        await viewModel.promptOnce()
        #expect(fixture.biometrics.prompts == 1 && fixture.session.stage == .locked)

        fixture.biometrics.succeeds = true
        await viewModel.unlockWithBiometrics()
        #expect(fixture.session.stage == .ready)
    }

    @Test func noBiometricKeyWhenTheDeviceLosesIt() {
        fixture.biometrics.available = nil
        #expect(fixture.unlockViewModel().biometry == nil)
    }
}

/// The finished sentence, with its values filled in.
private func english(_ resource: LocalizedStringResource?) -> String? {
    resource?.string(in: LanguageSettings.locale(for: .english))
}
