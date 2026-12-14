import Foundation
import Testing
@testable import vuelo

struct AccountStoreTests {
    @Test(arguments: [("Sample Traveller", "ST"), ("Ada Byron King Lovelace", "AL"), ("Ada", "A"), ("  ", "Z")])
    func initialsComeFromTheNameOrTheEmail(name: String, expected: String) {
        let store = AccountStore(details: AccountDetails(name: name, email: "zed@example.com"))
        #expect(store.initials == expected)
    }

    @Test func theDetailsAreRememberedAndForgotten() async {
        let fixture = Fixture()
        await AccountStore(auth: fixture.auth, defaults: fixture.defaults).refresh()

        fixture.auth.fails = true
        let later = AccountStore(auth: fixture.auth, defaults: fixture.defaults)
        await later.refresh()
        #expect(later.details?.name == "Sample Traveller")

        later.forget()
        #expect(AccountStore(auth: fixture.auth, defaults: fixture.defaults).details == nil)
    }
}

struct SettingsViewModelTests {
    private let fixture: Fixture

    init() throws {
        fixture = Fixture(biometry: .faceID)
        try fixture.setUpAccount()
    }

    private var model: SettingsViewModel { SettingsViewModel(services: fixture.services) }

    @Test func loggingOutEndsTheSessionAndDropsThePIN() async {
        await model.logOut()

        #expect(fixture.auth.calls == [.signOut])
        #expect(fixture.session.stage == .signedOut)
        #expect((fixture.pin as? FakePINService)?.pin == nil)
    }

    @Test func loggingOutWorksWithoutAConnection() async {
        fixture.auth.fails = true
        await model.logOut()
        #expect(fixture.session.stage == .signedOut)
    }

    @Test func faceIDIsOnlyTurnedOnOnceItSucceeds() async {
        let model = model
        fixture.biometrics.succeeds = false
        await model.setBiometrics(true)
        #expect(!model.biometricsEnabled)

        fixture.biometrics.succeeds = true
        await model.setBiometrics(true)
        #expect(fixture.session.biometricsEnabled)

        await model.setBiometrics(false)
        #expect(!fixture.session.biometricsEnabled)
    }

    @Test func changingThePINKeepsTheAppOpen() {
        let change = model.changePIN()
        change.type("654321")
        #expect(!change.isSaved)
        change.type("654321")

        #expect(change.isSaved)
        #expect(fixture.pin.matches("654321"))
        #expect(fixture.session.stage == .ready)
    }

    @Test func resettingThePINAsksForASignIn() {
        model.resetPIN()
        #expect(fixture.session.stage == .signedOut)
        #expect(fixture.session.isReauthenticating)
    }

    @Test func aNewNameIsSaved() async {
        let model = model
        await model.loadAccount()
        #expect(!model.canSaveName)

        model.name = "  Grace Hopper "
        await model.saveName()

        #expect(fixture.auth.calls == [.updateName("Grace Hopper")])
        #expect(model.initials == "GH")
        #expect(!model.canSaveName)
    }
}
