import Foundation

/// The few account calls the app makes, so the rules around them can be tested without a server.
protocol AccountAPI {
    /// Creates an account.
    ///
    /// - Parameters:
    ///   - name: The person's name.
    ///   - email: Their email address.
    ///   - password: The password they chose.
    func createUser(name: String, email: String, password: String) async throws

    /// Signs in with an email address and password.
    ///
    /// - Parameters:
    ///   - email: The account's email address.
    ///   - password: Its password.
    func createSession(email: String, password: String) async throws

    /// Signs in with Apple, which creates the account the first time.
    ///
    /// - Parameters:
    ///   - idToken: The token Apple signed.
    ///   - nonce: The one-time value whose hash is in the token.
    ///   - name: The person's name, which Apple gives only the first time.
    func createAppleSession(idToken: String, nonce: String, name: String?) async throws

    /// Signs out on this phone.
    func deleteCurrentSession() async throws

    /// Sends a password reset email.
    ///
    /// - Parameters:
    ///   - email: The account's email address.
    ///   - url: The web page where the reset finishes.
    func createRecovery(email: String, url: String) async throws

    /// Fetches the account that is signed in.
    ///
    /// - Returns: Its name and email.
    func currentAccount() async throws -> AccountDetails

    /// Changes the account's name.
    ///
    /// - Parameter name: The new name.
    func updateName(_ name: String) async throws
}

struct AppwriteAuthService: AuthService {
    let api: any AccountAPI
    let recoveryURL: String

    /// Creates an account and signs in to it.
    ///
    /// - Parameters:
    ///   - name: The person's name.
    ///   - email: Their email address.
    ///   - password: The password they chose.
    func signUp(name: String, email: String, password: String) async throws {
        try await api.createUser(name: name, email: email, password: password)
        try await signIn(email: email, password: password)
    }

    /// Signs in, after ending any session left from before.
    ///
    /// - Parameters:
    ///   - email: The account's email address.
    ///   - password: Its password.
    func signIn(email: String, password: String) async throws {
        await endOldSession()
        try await api.createSession(email: email, password: password)
    }

    /// Signs in with Apple, after ending any session left from before.
    ///
    /// - Parameters:
    ///   - identityToken: The token Apple signed, or nil if it gave none.
    ///   - nonce: The one-time value whose hash is in the token.
    ///   - name: The person's name, which Apple gives only the first time.
    func signInWithApple(identityToken: Data?, nonce: String, name: String?) async throws {
        guard let identityToken, let token = String(data: identityToken, encoding: .utf8) else {
            throw AuthError.badCredentials
        }
        await endOldSession()
        try await api.createAppleSession(idToken: token, nonce: nonce, name: name)
    }

    /// Sends a password reset email. Fails if there is no web page to finish the reset on.
    ///
    /// - Parameter email: The account's email address.
    func sendPasswordReset(email: String) async throws {
        guard !recoveryURL.isEmpty else { throw AuthError.unavailable }
        try await api.createRecovery(email: email, url: recoveryURL)
    }

    /// Fetches the account that is signed in.
    ///
    /// - Returns: Its name and email.
    func account() async throws -> AccountDetails {
        try await api.currentAccount()
    }

    /// Changes the account's name.
    ///
    /// - Parameter name: The new name.
    func updateName(_ name: String) async throws {
        try await api.updateName(name)
    }

    /// Signs out on this phone.
    func signOut() async throws {
        try await api.deleteCurrentSession()
    }

    /// Appwrite won't open a session while one is open, as after "Forgot PIN". There may be none.
    private func endOldSession() async {
        try? await api.deleteCurrentSession()
    }
}
