import Foundation

/// The few account calls the app makes, so the rules around them can be tested without a server.
protocol AccountAPI {
    func createUser(name: String, email: String, password: String) async throws
    func createSession(email: String, password: String) async throws
    func createAppleSession(idToken: String, nonce: String, name: String?) async throws
    func deleteCurrentSession() async throws
    func createRecovery(email: String, url: String) async throws
    func currentAccount() async throws -> AccountDetails
    func updateName(_ name: String) async throws
}

struct AppwriteAuthService: AuthService {
    let api: any AccountAPI
    let recoveryURL: String

    func signUp(name: String, email: String, password: String) async throws {
        try await api.createUser(name: name, email: email, password: password)
        try await signIn(email: email, password: password)
    }

    func signIn(email: String, password: String) async throws {
        await endOldSession()
        try await api.createSession(email: email, password: password)
    }

    func signInWithApple(identityToken: Data?, nonce: String, name: String?) async throws {
        guard let identityToken, let token = String(data: identityToken, encoding: .utf8) else {
            throw AuthError.badCredentials
        }
        await endOldSession()
        try await api.createAppleSession(idToken: token, nonce: nonce, name: name)
    }

    func sendPasswordReset(email: String) async throws {
        guard !recoveryURL.isEmpty else { throw AuthError.unavailable }
        try await api.createRecovery(email: email, url: recoveryURL)
    }

    func account() async throws -> AccountDetails {
        try await api.currentAccount()
    }

    func updateName(_ name: String) async throws {
        try await api.updateName(name)
    }

    func signOut() async throws {
        try await api.deleteCurrentSession()
    }

    /// Appwrite won't open a session while one is open, as after "Forgot PIN". There may be none.
    private func endOldSession() async {
        try? await api.deleteCurrentSession()
    }
}
