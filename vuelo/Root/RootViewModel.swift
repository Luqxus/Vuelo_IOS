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
        return Reminded(passes: signedIn ? services.passes.passes : [], locale: locale,
                        live: signedIn ? services.flights.live.details : [:])
    }

    struct Reminded: Equatable {
        var passes: [Pass]
        var locale: Locale
        var live: [Pass.ID: LiveDetails]
    }

    func updateReminders() async {
        // Passes that couldn't be read are not passes that are gone. Signing out still takes reminders back.
        let signedIn = stage != .signedOut && stage != .onboarding
        if signedIn, services.passes.loadFailed { return }
        await services.reminders.update(passes: reminded.passes, locale: locale, live: reminded.live)
    }

    func lock() { services.session.lock() }
    func refreshAirports() async { await services.airports.refresh() }

    func onboarding() -> OnboardingViewModel { OnboardingViewModel(session: services.session) }
    func authFlow() -> AuthFlowViewModel { AuthFlowViewModel(services: services) }
    func pinSetup() -> PINSetupViewModel { PINSetupViewModel(session: services.session) }

    func home() -> HomeViewModel {
        HomeViewModel(library: services.passes, airports: services.airports, account: services.account,
                      presetUpload: services.presetUpload, flights: services.flights)
    }

    func settings() -> SettingsViewModel { SettingsViewModel(services: services) }

    func unlock() -> UnlockViewModel { UnlockViewModel(services: services) }

    func enableBiometrics(_ kind: BiometryKind) -> EnableBiometricsViewModel {
        EnableBiometricsViewModel(kind: kind, services: services)
    }
}
