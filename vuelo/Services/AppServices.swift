import Appwrite
import Foundation

/// Everything the view models depend on, built once and passed down.
struct AppServices {
    let auth: any AuthService
    let biometrics: any BiometricsService
    let session: SessionService
    var passes = PassLibrary(store: InMemoryPassStore())
    var airports = AirportDirectory.inMemory()
    /// Set only by UI tests: the file "Upload pass" reads.
    var presetUpload: Data?

    static func live() -> AppServices {
        let biometrics = DeviceBiometricsService()
        let session = SessionService(biometrics: biometrics)
        guard AppwriteConfig.isConfigured else {
            return AppServices(auth: PlaceholderAuthService(), biometrics: biometrics, session: session,
                               passes: PassLibrary(store: FilePassStore()))
        }
        let client = appwriteClient()
        let passes = PassLibrary(store: FilePassStore(), remote: AppwritePassRemote(client: client))
        session.onSignIn = { passes.accountMayHaveChanged() }
        let airports = AirportDirectory.onDisk(remote: AppwriteAirportRemote(client: client))
        return AppServices(auth: appwriteAuth(client: client), biometrics: biometrics, session: session, passes: passes,
                           airports: airports)
    }

    static func appwriteClient() -> Client {
        Client()
            .setEndpoint(AppwriteConfig.endpoint)
            .setProject(AppwriteConfig.projectID)
    }

    /// Sign in against the project in `AppwriteConfig`.
    static func appwriteAuth(client: Client = appwriteClient()) -> AppwriteAuthService {
        AppwriteAuthService(api: AppwriteAccount(client: client), recoveryURL: AppwriteConfig.recoveryURL)
    }
}
