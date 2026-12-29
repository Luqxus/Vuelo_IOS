import Foundation

enum Validation {
    static let minimumPasswordLength = 8

    /// Checks a person's name.
    ///
    /// - Parameter name: What was typed.
    /// - Returns: What to ask for, or nil if the name is fine.
    static func nameError(_ name: String) -> LocalizedStringResource? {
        name.trimmingCharacters(in: .whitespaces).isEmpty ? "Enter your name." : nil
    }

    /// Checks that text looks like an email address.
    ///
    /// - Parameter email: What was typed.
    /// - Returns: What to ask for, or nil if the address is fine.
    static func emailError(_ email: String) -> LocalizedStringResource? {
        let pattern = /[^@\s]+@[^@\s]+\.[^@\s]{2,}/
        return email.trimmingCharacters(in: .whitespaces).wholeMatch(of: pattern) == nil
            ? "Enter a valid email address." : nil
    }

    /// Removes the spaces that keyboards and autofill often leave at either end.
    ///
    /// - Parameter text: What was typed.
    /// - Returns: The text without them.
    static func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Checks that a new password is long enough.
    ///
    /// - Parameter password: What was typed.
    /// - Returns: What to ask for, or nil if the password is fine.
    static func newPasswordError(_ password: String) -> LocalizedStringResource? {
        password.count < minimumPasswordLength ? "Use at least \(minimumPasswordLength) characters." : nil
    }
}
