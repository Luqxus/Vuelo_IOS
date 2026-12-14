import Foundation
@testable import vuelo

struct TestFailure: Error {}

/// Records what it was asked to do. It can fail, or hold a request open.
final class FakeAuthService: AuthService {
    enum Call: Equatable {
        case signUp(name: String, email: String, password: String)
        case signIn(email: String, password: String)
        case apple
        case passwordReset(email: String)
        case updateName(String)
        case signOut
    }

    private(set) var calls: [Call] = []
    var fails = false
    var failure: any Error = TestFailure()
    var holds = false
    private var held: [CheckedContinuation<Void, Never>] = []

    func signUp(name: String, email: String, password: String) async throws {
        try await record(.signUp(name: name, email: email, password: password))
    }

    func signIn(email: String, password: String) async throws {
        try await record(.signIn(email: email, password: password))
    }

    func signInWithApple(identityToken: Data?, nonce: String, name: String?) async throws {
        try await record(.apple)
    }

    func sendPasswordReset(email: String) async throws {
        try await record(.passwordReset(email: email))
    }

    var details = AccountDetails(name: "Sample Traveller", email: "traveller@example.com")

    func account() async throws -> AccountDetails {
        if fails { throw failure }
        return details
    }

    func updateName(_ name: String) async throws {
        try await record(.updateName(name))
        details.name = name
    }

    func signOut() async throws {
        try await record(.signOut)
    }

    /// Lets every held request finish.
    func release() {
        holds = false
        held.forEach { $0.resume() }
        held = []
    }

    private func record(_ call: Call) async throws {
        calls.append(call)
        if holds {
            await withCheckedContinuation { held.append($0) }
        }
        if fails { throw failure }
    }
}

final class FakePINService: PINService {
    private(set) var pin: String?
    var failsToSave = false

    func save(_ pin: String) throws {
        if failsToSave { throw TestFailure() }
        self.pin = pin
    }

    func matches(_ pin: String) -> Bool { self.pin == pin }
    func delete() { pin = nil }
}

final class FakeBiometricsService: BiometricsService {
    var available: BiometryKind?
    var succeeds = true
    private(set) var prompts = 0

    init(available: BiometryKind? = nil) {
        self.available = available
    }

    func authenticate(reason: String) async -> Bool {
        prompts += 1
        return succeeds
    }
}

final class TestClock {
    var date = Date(timeIntervalSince1970: 1_000_000)
    func advance(_ seconds: TimeInterval) { date += seconds }
}

/// A session and its collaborators, with storage that is this fixture's alone.
final class Fixture {
    let auth = FakeAuthService()
    let biometrics: FakeBiometricsService
    let pin: any PINService
    let clock = TestClock()
    private(set) var session: SessionService
    private(set) var services: AppServices

    private let suite = "vuelo.tests." + UUID().uuidString
    let defaults: UserDefaults

    init(pin: any PINService = FakePINService(), biometry: BiometryKind? = nil) {
        self.pin = pin
        biometrics = FakeBiometricsService(available: biometry)
        defaults = UserDefaults(suiteName: suite)!
        session = SessionService(defaults: defaults, pin: pin, biometrics: biometrics, now: { [clock] in clock.date })
        services = AppServices(auth: auth, biometrics: biometrics, session: session,
                               account: AccountStore(auth: auth))
    }

    /// Throws away everything held in memory, as quitting the app would.
    func relaunch() {
        session = SessionService(defaults: defaults, pin: pin, biometrics: biometrics, now: { [clock] in clock.date })
        services = AppServices(auth: auth, biometrics: biometrics, session: session,
                               account: AccountStore(auth: auth))
    }

    /// Gets past onboarding, sign in and PIN setup.
    func setUpAccount(pin digits: String = "123456", biometricsOn: Bool = false) throws {
        session.finishOnboarding()
        session.completeSignIn()
        try session.savePIN(digits)
        session.finishBiometricsOffer(enabled: biometricsOn)
    }

    func unlockViewModel() -> UnlockViewModel {
        UnlockViewModel(services: services, now: { [clock] in clock.date })
    }

    isolated deinit {
        pin.delete()
        defaults.removePersistentDomain(forName: suite)
    }
}

extension UnlockViewModel {
    func type(_ digits: String) {
        digits.compactMap(\.wholeNumberValue).forEach(append)
    }
}

extension PINSetupViewModel {
    func type(_ digits: String) {
        digits.compactMap(\.wholeNumberValue).forEach(append)
    }
}
