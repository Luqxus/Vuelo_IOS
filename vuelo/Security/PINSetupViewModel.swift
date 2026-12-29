import Foundation

@Observable
final class PINSetupViewModel {
    let length = 6
    private(set) var entry: String
    private(set) var errorMessage: LocalizedStringResource?
    private var firstPIN: String?
    /// True once the two entries matched and the PIN was stored.
    private(set) var isSaved = false

    private let session: SessionService

    init(firstPIN: String? = nil, entry: String = "", errorMessage: LocalizedStringResource? = nil, session: SessionService) {
        self.firstPIN = firstPIN
        self.entry = entry
        self.errorMessage = errorMessage
        self.session = session
    }

    var confirming: Bool { firstPIN != nil }

    /// Adds a digit. The last one moves on to confirming the PIN, or checks that both entries match.
    ///
    /// - Parameter digit: The key pressed, from 0 to 9.
    func append(_ digit: Int) {
        // After a mismatch the full row stays on screen until the next key press.
        if entry.count == length { entry = "" }
        errorMessage = nil
        entry.append(String(digit))
        guard entry.count == length else { return }

        guard let firstPIN else {
            firstPIN = entry
            entry = ""
            return
        }
        guard entry == firstPIN else {
            errorMessage = "PINs do not match. Try again."
            return
        }
        do {
            try session.savePIN(entry)
            isSaved = true
        } catch {
            errorMessage = "Couldn't save your PIN. Try again."
        }
    }

    /// Removes the last digit.
    func deleteLast() {
        errorMessage = nil
        if !entry.isEmpty { entry.removeLast() }
    }

    /// Forgets both entries and goes back to choosing a PIN.
    func startOver() {
        firstPIN = nil
        entry = ""
        errorMessage = nil
    }
}
