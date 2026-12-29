import Foundation

extension AppServices {
    /// The services this launch runs on: the real ones, unless a UI test asked otherwise.
    ///
    /// - Parameter arguments: The launch arguments, which iOS puts in the user defaults.
    /// - Returns: The services.
    static func forLaunch(arguments: UserDefaults = .standard) -> AppServices {
        #if DEBUG
        if arguments.bool(forKey: "uiTesting") {
            return uiTesting(arguments)
        }
        #endif
        return live()
    }
}

#if DEBUG
/// Stands in for Face ID, which a UI test can't answer.
private struct ScriptedBiometricsService: BiometricsService {
    let available: BiometryKind?
    let succeeds: Bool

    /// Answers as the UI test asked.
    ///
    /// - Parameter reason: Not used.
    /// - Returns: Whether the test wants it to succeed.
    func authenticate(reason: String) async -> Bool { succeeds }
}

extension AppServices {
    /// Services with their own storage, so UI tests never touch the real session or PIN.
    ///
    /// Launch arguments: `-uiTestSeed fresh|signedOut|locked`, `-uiTestBiometry faceID`,
    /// `-uiTestBiometrySucceeds YES`, `-uiTestPasses sample|wipe` (wipe forgets the passes on the phone), `-uiTestUpload pass|blank|<path>` to give
    /// "Upload pass" a picture, `-uiTestFlights sample` for a made-up live flight, `-uiTestKeepState YES` to relaunch without a reset and
    /// `-uiTestBackend appwrite` for end-to-end tests, which sign in against the real project.
    ///
    /// - Parameter arguments: The launch arguments.
    /// - Returns: The services.
    private static func uiTesting(_ arguments: UserDefaults) -> AppServices {
        let suite = "vuelo.uitests"
        let pin = KeychainPINService(service: "vuelo.uitests.pin")
        let defaults = UserDefaults(suiteName: suite)!
        let keepsState = arguments.bool(forKey: "uiTestKeepState")
        if !keepsState {
            defaults.removePersistentDomain(forName: suite)
            pin.delete()
        }

        let biometrics = ScriptedBiometricsService(
            available: arguments.string(forKey: "uiTestBiometry") == "faceID" ? .faceID : nil,
            succeeds: arguments.bool(forKey: "uiTestBiometrySucceeds")
        )
        let session = SessionService(defaults: defaults, pin: pin, biometrics: biometrics)

        let seed = arguments.string(forKey: "uiTestSeed") ?? "fresh"
        if !keepsState && seed != "fresh" {
            session.finishOnboarding()
            if seed == "locked" {
                session.completeSignIn()
                do {
                    try session.savePIN("123456")
                } catch {
                    fatalError("Could not seed the test PIN: \(error)")
                }
                session.finishBiometricsOffer(enabled: biometrics.available != nil)
                session.lock()
            }
        }
        // Only made when asked for: Appwrite crashes on an empty address, and a build for tests can have no IDs.
        let client = arguments.string(forKey: "uiTestBackend") == "appwrite" ? appwriteClient() : nil
        let auth: any AuthService = client.map { appwriteAuth(client: $0) } ?? PlaceholderAuthService()

        let store = FilePassStore(url: URL.temporaryDirectory.appending(path: "uitest-passes.json"))
        let choice = arguments.string(forKey: "uiTestPasses")
        if !keepsState || choice == "wipe" {
            try? FileManager.default.removeItem(at: store.url)
        }
        if choice == "sample" {
            try? store.save(PassArchive(passes: Pass.samples()))
        }
        let passes = PassLibrary(store: store, remote: client.map { AppwritePassRemote(client: $0) })
        let account = AccountStore(auth: auth, defaults: defaults)
        session.onSignIn = {
            passes.accountMayHaveChanged()
            account.forget()
        }

        let upload: Data? = switch arguments.string(forKey: "uiTestUpload") {
        case "pass": SamplePicture.png(barcode: Pass.samples()[0].barcode)
        case "blank": SamplePicture.png(barcode: "")
        // A file on the Mac, which the Simulator can read.
        case let path?: FileManager.default.contents(atPath: path)
        case nil: nil
        }
        let flights = arguments.string(forKey: "uiTestFlights") == "sample"
            ? FlightTracker(source: SampleFlightStatusSource(), weather: .sample()) : FlightTracker()
        return AppServices(auth: auth, biometrics: biometrics, session: session, passes: passes,
                           account: account,
                           language: LanguageSettings(defaults: defaults, domain: suite), flights: flights,
                           presetUpload: upload)
    }
}
#endif
