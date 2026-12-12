import Foundation

@Observable
final class EnableBiometricsViewModel {
    let kind: BiometryKind
    private(set) var isWorking = false

    private let biometrics: any BiometricsService
    private let session: SessionService

    init(kind: BiometryKind, services: AppServices) {
        self.kind = kind
        biometrics = services.biometrics
        session = services.session
    }

    func enable() async {
        guard !isWorking else { return }
        isWorking = true
        defer { isWorking = false }
        if await biometrics.authenticate(reason: "Unlock Vuelo with \(kind.name).") {
            session.finishBiometricsOffer(enabled: true)
        }
    }

    func skip() {
        session.finishBiometricsOffer(enabled: false)
    }
}
