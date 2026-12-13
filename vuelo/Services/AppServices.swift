import Appwrite
import Foundation

/// Everything the view models depend on, built once and passed down.
struct AppServices {
    let auth: any AuthService
    let biometrics: any BiometricsService
    let session: SessionService

    static func live() -> AppServices {
        let biometrics = DeviceBiometricsService()
        let session = SessionService(biometrics: biometrics)
        guard AppwriteConfig.isConfigured else {
            return AppServices(auth: PlaceholderAuthService(), biometrics: biometrics, session: session)
        }
        return AppServices(auth: appwriteAuth(), biometrics: biometrics, session: session)
    }

    /// Sign in against the project in `AppwriteConfig`.
    static func appwriteAuth() -> AppwriteAuthService {
        let client = Client()
            .setEndpoint(AppwriteConfig.endpoint)
            .setProject(AppwriteConfig.projectID)
        return AppwriteAuthService(api: AppwriteAccount(client: client), recoveryURL: AppwriteConfig.recoveryURL)
    }
}
