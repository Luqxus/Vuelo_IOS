import Foundation

/// Everything the view models depend on, built once and passed down.
struct AppServices {
    let auth: any AuthService
    let biometrics: any BiometricsService
    let session: SessionService

    static func live() -> AppServices {
        let biometrics = DeviceBiometricsService()
        return AppServices(
            auth: PlaceholderAuthService(),
            biometrics: biometrics,
            session: SessionService(biometrics: biometrics)
        )
    }
}
