import Foundation

@Observable
final class UnlockViewModel {
    let length = 6
    private(set) var entry: String
    private(set) var errorMessage: String?
    private(set) var secondsLeft = 0
    var showsForgotPIN: Bool

    /// Face ID or Touch ID, when the user turned it on and the device still has it.
    let biometry: BiometryKind?

    private var hasPrompted = false
    private let session: SessionService
    private let biometrics: any BiometricsService
    private let now: () -> Date

    init(
        services: AppServices,
        entry: String = "",
        errorMessage: String? = nil,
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
        refreshLockout()
    }

    var isLockedOut: Bool { secondsLeft > 0 }
    var title: String { isLockedOut ? "Too many attempts" : "Welcome back" }
    var filledDots: Int { isLockedOut ? length : entry.count }
    var message: String? { isLockedOut ? "Locked for 5 minutes" : errorMessage }

    var subtitle: String {
        guard isLockedOut else { return "Enter your PIN to open Vuelo." }
        return String(format: "Try again in %02d:%02d.", secondsLeft / 60, secondsLeft % 60)
    }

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
            errorMessage = "Wrong PIN. \(attemptsLeft) \(attemptsLeft == 1 ? "attempt" : "attempts") left."
        case .lockedOut:
            refreshLockout()
        }
    }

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

    func unlockWithBiometrics() async {
        guard let biometry, !isLockedOut else { return }
        if await biometrics.authenticate(reason: "Unlock Vuelo with \(biometry.name).") {
            session.unlockWithBiometrics()
        }
    }

    func refreshLockout() {
        let wasLockedOut = isLockedOut
        secondsLeft = session.lockoutEnd.map { max(1, Int($0.timeIntervalSince(now()).rounded(.up))) } ?? 0
        if wasLockedOut && !isLockedOut {
            entry = ""
            errorMessage = nil
        }
    }

    func runCountdown() async {
        while !Task.isCancelled {
            refreshLockout()
            try? await Task.sleep(for: .seconds(1))
        }
    }

    func signInAgain() {
        session.requireSignIn()
    }
}
