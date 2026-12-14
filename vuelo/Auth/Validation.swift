import Foundation

enum Validation {
    static let minimumPasswordLength = 8

    static func nameError(_ name: String) -> LocalizedStringResource? {
        name.trimmingCharacters(in: .whitespaces).isEmpty ? "Enter your name." : nil
    }

    static func emailError(_ email: String) -> LocalizedStringResource? {
        let pattern = /[^@\s]+@[^@\s]+\.[^@\s]{2,}/
        return email.trimmingCharacters(in: .whitespaces).wholeMatch(of: pattern) == nil
            ? "Enter a valid email address." : nil
    }

    /// Keyboards and autofill often leave a space at either end.
    static func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func newPasswordError(_ password: String) -> LocalizedStringResource? {
        password.count < minimumPasswordLength ? "Use at least \(minimumPasswordLength) characters." : nil
    }
}
