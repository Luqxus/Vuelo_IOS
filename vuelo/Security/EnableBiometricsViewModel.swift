import Foundation

@Observable
final class EnableBiometricsViewModel {
    let kind: BiometryKind
    private(set) var isWorking = false

    private let biometrics: any BiometricsService
    private let session: SessionService
    private let language: LanguageSettings

    init(kind: BiometryKind, services: AppServices) {
        self.kind = kind
        biometrics = services.biometrics
        session = services.session
        language = services.language
    }

    func enable() async {
        guard !isWorking else { return }
        isWorking = true
        defer { isWorking = false }
        let reason: LocalizedStringResource = "Unlock Vuelo with \(kind.name)."
        if await biometrics.authenticate(reason: reason.string(in: language.locale)) {
            session.finishBiometricsOffer(enabled: true)
        }
    }

    func skip() {
        session.finishBiometricsOffer(enabled: false)
    }
}
