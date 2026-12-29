import Foundation

@Observable
final class RootViewModel {
    private let services: AppServices

    init(services: AppServices) {
        self.services = services
    }

    var stage: SessionStage { services.session.stage }
    var locale: Locale { services.language.locale }
    var appearance: AppAppearance { services.appearance.chosen }
    var biometryKind: BiometryKind? { services.biometrics.available }

    /// What the reminders are made from. Nothing once signed out, so that they are taken back.
    var reminded: Reminded {
        let signedIn = stage != .signedOut && stage != .onboarding
        return Reminded(passes: signedIn ? services.passes.passes : [], locale: locale)
    }

    struct Reminded: Equatable {
        var passes: [Pass]
        var locale: Locale
    }

    /// Sets the boarding reminders again from the passes. Leaves them alone if the passes couldn't be read.
    func updateReminders() async {
        // Passes that couldn't be read are not passes that are gone. Signing out still takes reminders back.
        let signedIn = stage != .signedOut && stage != .onboarding
        if signedIn, services.passes.loadFailed { return }
        await services.reminders.update(passes: reminded.passes, locale: locale)
    }

    /// Locks the app, so that it asks for the PIN.
    func lock() { services.session.lock() }

    /// Fetches changes to the airport list.
    func refreshAirports() async { await services.airports.refresh() }

    /// Makes the onboarding screen's view model.
    ///
    /// - Returns: A new view model.
    func onboarding() -> OnboardingViewModel { OnboardingViewModel(session: services.session) }

    /// Makes the view model for signing in and signing up.
    ///
    /// - Returns: A new view model.
    func authFlow() -> AuthFlowViewModel { AuthFlowViewModel(services: services) }

    /// Makes the view model for choosing a PIN.
    ///
    /// - Returns: A new view model.
    func pinSetup() -> PINSetupViewModel { PINSetupViewModel(session: services.session) }

    /// Makes the Home screen's view model.
    ///
    /// - Returns: A new view model.
    func home() -> HomeViewModel {
        HomeViewModel(library: services.passes, airports: services.airports, account: services.account,
                      presetUpload: services.presetUpload, flights: services.flights)
    }

    /// Makes the Settings screen's view model.
    ///
    /// - Returns: A new view model.
    func settings() -> SettingsViewModel { SettingsViewModel(services: services) }

    /// Makes the unlock screen's view model.
    ///
    /// - Returns: A new view model.
    func unlock() -> UnlockViewModel { UnlockViewModel(services: services) }

    /// Makes the view model that offers Face ID or Touch ID.
    ///
    /// - Parameter kind: What the phone has.
    /// - Returns: A new view model.
    func enableBiometrics(_ kind: BiometryKind) -> EnableBiometricsViewModel {
        EnableBiometricsViewModel(kind: kind, services: services)
    }
}
