import Foundation

@Observable
final class RootViewModel {
    private let services: AppServices

    init(services: AppServices) {
        self.services = services
    }

    var stage: SessionStage { services.session.stage }
    var biometryKind: BiometryKind? { services.biometrics.available }

    func lock() { services.session.lock() }
    func refreshAirports() async { await services.airports.refresh() }

    func onboarding() -> OnboardingViewModel { OnboardingViewModel(session: services.session) }
    func authFlow() -> AuthFlowViewModel { AuthFlowViewModel(services: services) }
    func pinSetup() -> PINSetupViewModel { PINSetupViewModel(session: services.session) }

    func home() -> HomeViewModel {
        HomeViewModel(library: services.passes, airports: services.airports, presetUpload: services.presetUpload)
    }

    func unlock() -> UnlockViewModel { UnlockViewModel(services: services) }

    func enableBiometrics(_ kind: BiometryKind) -> EnableBiometricsViewModel {
        EnableBiometricsViewModel(kind: kind, services: services)
    }
}
