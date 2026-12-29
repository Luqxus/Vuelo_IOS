import Appwrite
import Foundation

/// Everything the view models depend on, built once and passed down.
struct AppServices {
    let auth: any AuthService
    let biometrics: any BiometricsService
    let session: SessionService
    var passes = PassLibrary(store: InMemoryPassStore())
    var airports = AirportDirectory.inMemory()
    /// The signed-in person's name and email, kept on the phone.
    var account = AccountStore()
    var language = LanguageSettings()
    var appearance = AppearanceSettings()
    var flights = FlightTracker()
    var reminders = BoardingReminders()
    /// Set only by UI tests: the file "Upload pass" reads.
    var presetUpload: Data?

    /// Makes the real services, or ones that stay on the phone in a build without Appwrite IDs.
    ///
    /// - Returns: The services.
    static func live() -> AppServices {
        let biometrics = DeviceBiometricsService()
        let session = SessionService(biometrics: biometrics)
        guard AppwriteConfig.isConfigured else {
            let auth = PlaceholderAuthService()
            return AppServices(auth: auth, biometrics: biometrics, session: session,
                               passes: PassLibrary(store: FilePassStore()),
                               account: AccountStore(auth: auth, defaults: .standard))
        }
        let client = appwriteClient()
        let passes = PassLibrary(store: FilePassStore(), remote: AppwritePassRemote(client: client))
        let auth = appwriteAuth(client: client)
        let account = AccountStore(auth: auth, defaults: .standard)
        session.onSignIn = {
            passes.accountMayHaveChanged()
            account.forget()
        }
        let airports = AirportDirectory.onDisk(remote: AppwriteAirportRemote(client: client))
        let zones = AirportTimeZones()
        let reminders = BoardingReminders(center: SystemNotifications(),
                                          timeZone: { await zones.zone(of: airports.airport($0)) })
        return AppServices(auth: auth, biometrics: biometrics, session: session, passes: passes,
                           airports: airports, account: account,
                           flights: FlightTracker(source: AppwriteFlightStatusSource(client: client),
                                                  weather: WeatherTracker(source: OpenMeteoWeatherSource(),
                                                                          locate: { airports.airport($0) })),
                           reminders: reminders)
    }

    /// Makes a connection to the project in `AppwriteConfig`.
    ///
    /// - Returns: The client.
    static func appwriteClient() -> Client {
        Client()
            .setEndpoint(AppwriteConfig.endpoint)
            .setProject(AppwriteConfig.projectID)
    }

    /// Sign in against the project in `AppwriteConfig`.
    ///
    /// - Parameter client: The connection to use.
    /// - Returns: The service.
    static func appwriteAuth(client: Client = appwriteClient()) -> AppwriteAuthService {
        AppwriteAuthService(api: AppwriteAccount(client: client), recoveryURL: AppwriteConfig.recoveryURL)
    }
}
