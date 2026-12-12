import Foundation
import SwiftData

extension AppServices {
    /// The services this launch runs on: the real ones, unless a UI test asked otherwise.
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
    func authenticate(reason: String) async -> Bool { succeeds }
}

extension AppServices {
    /// Services with their own storage, so UI tests never touch the real session or PIN.
    ///
    /// Launch arguments: `-uiTestSeed fresh|signedOut|locked|ready`, `-uiTestBiometry faceID`,
    /// `-uiTestBiometrySucceeds YES` and `-uiTestKeepState YES` to relaunch without a reset.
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
            if seed == "locked" || seed == "ready" {
                session.completeSignIn()
                do {
                    try session.savePIN("123456")
                } catch {
                    fatalError("Could not seed the test PIN: \(error)")
                }
                session.finishBiometricsOffer(enabled: biometrics.available != nil)
                if seed == "locked" {
                    session.lock()
                }
            }
        }
        return AppServices(auth: PlaceholderAuthService(), biometrics: biometrics, session: session)
    }
}
#endif

extension ModelContainer {
    /// Where tickets are kept. A UI test gets made-up ones in memory, so real ones are never touched.
    static func tickets(arguments: UserDefaults = .standard) -> ModelContainer {
        #if DEBUG
        if arguments.bool(forKey: "uiTesting") {
            return SampleData.container()
        }
        #endif
        do {
            return try ModelContainer(for: Ticket.self)
        } catch {
            fatalError("The ticket store could not be opened: \(error)")
        }
    }
}
