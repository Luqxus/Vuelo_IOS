import Foundation

enum AuthError: Error, Equatable {
    case emailTaken, badCredentials, unavailable
}

/// What the account says about its owner.
nonisolated struct AccountDetails: Codable, Equatable, Sendable {
    var name: String
    var email: String
}

protocol AuthService {
    /// Creates an account and signs in to it.
    ///
    /// - Parameters:
    ///   - name: The person's name.
    ///   - email: Their email address.
    ///   - password: The password they chose.
    func signUp(name: String, email: String, password: String) async throws

    /// Signs in with an email address and password.
    ///
    /// - Parameters:
    ///   - email: The account's email address.
    ///   - password: Its password.
    func signIn(email: String, password: String) async throws

    /// Signs in with Apple, which creates the account the first time.
    ///
    /// - Parameters:
    ///   - identityToken: The token Apple signed, or nil if it gave none.
    ///   - nonce: The unhashed value whose hash was sent to Apple.
    ///   - name: The person's name, which is only known the first time.
    func signInWithApple(identityToken: Data?, nonce: String, name: String?) async throws

    /// Sends a password reset email.
    ///
    /// - Parameter email: The account's email address.
    func sendPasswordReset(email: String) async throws

    /// Fetches the account that is signed in.
    ///
    /// - Returns: Its name and email.
    func account() async throws -> AccountDetails

    /// Changes the account's name.
    ///
    /// - Parameter name: The new name.
    func updateName(_ name: String) async throws
    /// Ends the session on the server. Signing out on the phone goes ahead even if this fails.
    func signOut() async throws
}

/// Stands in while no backend is configured. It creates no account, checks no password
/// and sends no email: every well-formed request succeeds. Nothing is stored.
struct PlaceholderAuthService: AuthService {
    /// Accepts anyone.
    ///
    /// - Parameters:
    ///   - name: Not used.
    ///   - email: Not used.
    ///   - password: Not used.
    func signUp(name: String, email: String, password: String) async throws {}

    /// Accepts anyone.
    ///
    /// - Parameters:
    ///   - email: Not used.
    ///   - password: Not used.
    func signIn(email: String, password: String) async throws {}

    /// Accepts anyone.
    ///
    /// - Parameters:
    ///   - identityToken: Not used.
    ///   - nonce: Not used.
    ///   - name: Not used.
    func signInWithApple(identityToken: Data?, nonce: String, name: String?) async throws {}

    /// Does nothing: there is nowhere to send an email from.
    ///
    /// - Parameter email: Not used.
    func sendPasswordReset(email: String) async throws {}

    /// Gives a made-up account.
    ///
    /// - Returns: Its name and email.
    func account() async throws -> AccountDetails {
        AccountDetails(name: "Sample Traveller", email: "traveller@example.com")
    }

    /// Does nothing: there is no account to change.
    ///
    /// - Parameter name: Not used.
    func updateName(_ name: String) async throws {}

    /// Does nothing: there is no session to end.
    func signOut() async throws {}
}
