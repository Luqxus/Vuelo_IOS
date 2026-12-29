import Foundation
import Observation

enum SessionStage {
    case onboarding, signedOut, createPIN, locked, offerBiometrics, ready
}

enum PINAttempt: Equatable {
    case correct
    case wrong(attemptsLeft: Int)
    case lockedOut(until: Date)
}

/// Remembers how far the user has got between launches, and whether the app is unlocked.
@Observable
final class SessionService {
    static let maximumAttempts = 3
    static let lockoutDuration: TimeInterval = 5 * 60

    private enum Key {
        static let seenOnboarding = "hasSeenOnboarding"
        static let signedIn = "isSignedIn"
        static let hasPIN = "hasPIN"
        static let biometricsAsked = "biometricsAsked"
        static let biometricsEnabled = "biometricsEnabled"
        static let failedAttempts = "failedPINAttempts"
        static let lockoutEnd = "pinLockoutEnd"
        static let reauthenticating = "isReauthenticating"
    }

    private(set) var stage: SessionStage

    /// Told of every successful sign up or sign in.
    @ObservationIgnored var onSignIn: () -> Void = {}

    /// Never saved, so every launch starts locked.
    @ObservationIgnored private var isUnlocked = false

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let pin: any PINService
    @ObservationIgnored private let biometrics: any BiometricsService
    @ObservationIgnored private let now: () -> Date

    init(
        defaults: UserDefaults = .standard,
        pin: any PINService = KeychainPINService(),
        biometrics: any BiometricsService = DeviceBiometricsService(),
        now: @escaping () -> Date = Date.init
    ) {
        self.defaults = defaults
        self.pin = pin
        self.biometrics = biometrics
        self.now = now
        stage = .onboarding
        stage = storedStage
    }

    private var storedStage: SessionStage {
        if !defaults.bool(forKey: Key.seenOnboarding) { return .onboarding }
        if !defaults.bool(forKey: Key.signedIn) { return .signedOut }
        if !defaults.bool(forKey: Key.hasPIN) { return .createPIN }
        if !isUnlocked { return .locked }
        if !defaults.bool(forKey: Key.biometricsAsked), biometrics.available != nil { return .offerBiometrics }
        return .ready
    }

    /// Remembers that onboarding was seen, and moves on.
    func finishOnboarding() {
        defaults.set(true, forKey: Key.seenOnboarding)
        stage = storedStage
    }

    /// Call after a successful sign up or sign in. A PIN is always chosen afresh.
    func completeSignIn() {
        onSignIn()
        clearPIN()
        clearFailedAttempts()
        defaults.removeObject(forKey: Key.reauthenticating)
        defaults.set(true, forKey: Key.signedIn)
        stage = storedStage
    }

    /// Saves the person's PIN and lets them in.
    ///
    /// - Parameter digits: The PIN's digits.
    func savePIN(_ digits: String) throws {
        try pin.save(digits)
        defaults.set(true, forKey: Key.hasPIN)
        isUnlocked = true
        stage = storedStage
    }

    /// Remembers the answer to the Face ID or Touch ID offer, and moves on.
    ///
    /// - Parameter enabled: Whether to unlock with it from now on.
    func finishBiometricsOffer(enabled: Bool) {
        defaults.set(true, forKey: Key.biometricsAsked)
        defaults.set(enabled, forKey: Key.biometricsEnabled)
        stage = storedStage
    }

    /// Log out: the PIN goes with the session.
    func signOut() {
        clearPIN()
        clearFailedAttempts()
        defaults.removeObject(forKey: Key.reauthenticating)
        defaults.set(false, forKey: Key.signedIn)
        stage = storedStage
    }

    /// Call with true only after Face ID or Touch ID has succeeded.
    ///
    /// - Parameter enabled: Whether to unlock with it from now on.
    func setBiometricsEnabled(_ enabled: Bool) {
        defaults.set(enabled, forKey: Key.biometricsEnabled)
    }

    // MARK: - Locking

    var biometricsEnabled: Bool { defaults.bool(forKey: Key.biometricsEnabled) }

    /// True after "Forgot PIN", until the user has signed in again.
    var isReauthenticating: Bool { defaults.bool(forKey: Key.reauthenticating) }

    /// When the current lockout ends, or nil if the PIN can be tried now.
    var lockoutEnd: Date? {
        guard let end = defaults.object(forKey: Key.lockoutEnd) as? Date else { return nil }
        // If the clock has been moved back, don't make the wait any longer than a full lockout.
        let latest = now().addingTimeInterval(Self.lockoutDuration)
        if end > latest {
            defaults.set(latest, forKey: Key.lockoutEnd)
            return latest
        }
        if end > now() { return end }
        clearFailedAttempts()
        return nil
    }

    /// Locks the app, so that it asks for the PIN.
    func lock() {
        isUnlocked = false
        stage = storedStage
    }

    /// Tries a PIN. Too many wrong ones lock the keypad for a while.
    ///
    /// - Parameter digits: The digits typed.
    /// - Returns: Whether it was right, how many attempts are left, or when the keypad opens again.
    func submitPIN(_ digits: String) -> PINAttempt {
        if let end = lockoutEnd { return .lockedOut(until: end) }
        if pin.matches(digits) {
            unlock()
            return .correct
        }
        let failed = defaults.integer(forKey: Key.failedAttempts) + 1
        defaults.set(failed, forKey: Key.failedAttempts)
        guard failed >= Self.maximumAttempts else {
            return .wrong(attemptsLeft: Self.maximumAttempts - failed)
        }
        let end = now().addingTimeInterval(Self.lockoutDuration)
        defaults.set(end, forKey: Key.lockoutEnd)
        return .lockedOut(until: end)
    }

    /// Call only after Face ID or Touch ID has succeeded.
    func unlockWithBiometrics() {
        guard biometricsEnabled, lockoutEnd == nil else { return }
        unlock()
    }

    /// Forgot PIN: the old PIN is thrown away and the user has to sign in again.
    func requireSignIn() {
        clearPIN()
        defaults.set(true, forKey: Key.reauthenticating)
        defaults.set(false, forKey: Key.signedIn)
        stage = storedStage
    }

    /// Lets the person in and forgets earlier wrong attempts.
    private func unlock() {
        clearFailedAttempts()
        isUnlocked = true
        stage = storedStage
    }

    /// Forgets the PIN and the Face ID or Touch ID choice.
    private func clearPIN() {
        pin.delete()
        isUnlocked = false
        for key in [Key.hasPIN, Key.biometricsAsked, Key.biometricsEnabled] {
            defaults.removeObject(forKey: key)
        }
    }

    /// Forgets wrong attempts and opens the keypad again.
    private func clearFailedAttempts() {
        defaults.removeObject(forKey: Key.failedAttempts)
        defaults.removeObject(forKey: Key.lockoutEnd)
    }
}
