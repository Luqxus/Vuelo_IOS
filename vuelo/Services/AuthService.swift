import Foundation

protocol AuthService {
    func signUp(name: String, email: String, password: String) async throws
    func signIn(email: String, password: String) async throws
    func signInWithApple(identityToken: Data?) async throws
    func sendPasswordReset(email: String) async throws
}

/// Stands in until there is a backend. It creates no account, checks no password
/// and sends no email: every well-formed request succeeds. Nothing is stored.
struct PlaceholderAuthService: AuthService {
    func signUp(name: String, email: String, password: String) async throws {}
    func signIn(email: String, password: String) async throws {}
    // TODO: the backend must verify the identity token before this is trusted.
    func signInWithApple(identityToken: Data?) async throws {}
    func sendPasswordReset(email: String) async throws {}
}
