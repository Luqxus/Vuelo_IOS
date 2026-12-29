import Foundation

@Observable
final class UnlockViewModel {
    let length = 6
    private(set) var entry: String
    private(set) var errorMessage: LocalizedStringResource?
    private(set) var secondsLeft = 0
    var showsForgotPIN: Bool

    /// Face ID or Touch ID, when the user turned it on and the device still has it.
    let biometry: BiometryKind?

    private var hasPrompted = false
    private let session: SessionService
    private let biometrics: any BiometricsService
    private let now: () -> Date
    private let language: LanguageSettings

    init(
        services: AppServices,
        entry: String = "",
        errorMessage: LocalizedStringResource? = nil,
        showsForgotPIN: Bool = false,
        now: @escaping () -> Date = Date.init
    ) {
        session = services.session
        biometrics = services.biometrics
        biometry = services.session.biometricsEnabled ? services.biometrics.available : nil
        self.entry = entry
        self.errorMessage = errorMessage
        self.showsForgotPIN = showsForgotPIN
        self.now = now
        language = services.language
        refreshLockout()
    }

    var isLockedOut: Bool { secondsLeft > 0 }
    var title: LocalizedStringResource { isLockedOut ? "Too many attempts" : "Welcome back" }
    var filledDots: Int { isLockedOut ? length : entry.count }
    var message: LocalizedStringResource? { isLockedOut ? "Locked for 5 minutes" : errorMessage }

    var subtitle: LocalizedStringResource {
        guard isLockedOut else { return "Enter your PIN to open Vuelo." }
        let time = String(format: "%02d:%02d", secondsLeft / 60, secondsLeft % 60)
        return "Try again in \(time)."
    }

    /// Adds a digit. The last one checks the PIN. Does nothing while the keypad is locked.
    ///
    /// - Parameter digit: The key pressed, from 0 to 9.
    func append(_ digit: Int) {
        guard !isLockedOut else { return }
        // After a wrong PIN the full row stays on screen until the next key press.
        if entry.count == length { entry = "" }
        errorMessage = nil
        entry.append(String(digit))
        guard entry.count == length else { return }

        switch session.submitPIN(entry) {
        case .correct:
            break
        case .wrong(let attemptsLeft):
            errorMessage = "Wrong PIN. \(attemptsLeft) attempts left."
        case .lockedOut:
            refreshLockout()
        }
    }

    /// Removes the last digit. Does nothing while the keypad is locked.
    func deleteLast() {
        guard !isLockedOut else { return }
        errorMessage = nil
        if !entry.isEmpty { entry.removeLast() }
    }

    /// Asks for Face ID or Touch ID once when the screen opens. The key asks again.
    func promptOnce() async {
        guard !hasPrompted, !showsForgotPIN else { return }
        hasPrompted = true
        await unlockWithBiometrics()
    }

    /// Asks for Face ID or Touch ID, and unlocks if that succeeds.
    func unlockWithBiometrics() async {
        guard let biometry, !isLockedOut else { return }
        let reason: LocalizedStringResource = "Unlock Vuelo with \(biometry.name)."
        if await biometrics.authenticate(reason: reason.string(in: language.locale)) {
            session.unlockWithBiometrics()
        }
    }

    /// Works out how long the keypad stays locked, and clears the entry once that ends.
    func refreshLockout() {
        let wasLockedOut = isLockedOut
        secondsLeft = session.lockoutEnd.map { max(1, Int($0.timeIntervalSince(now()).rounded(.up))) } ?? 0
        if wasLockedOut && !isLockedOut {
            entry = ""
            errorMessage = nil
        }
    }

    /// Updates the time left every second, until the task is cancelled.
    func runCountdown() async {
        while !Task.isCancelled {
            refreshLockout()
            try? await Task.sleep(for: .seconds(1))
        }
    }

    /// Goes to the sign in screen, for someone who forgot their PIN.
    func signInAgain() {
        session.requireSignIn()
    }
}
