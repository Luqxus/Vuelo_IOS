import Foundation

enum AuthError: Error, Equatable {
    case emailTaken, badCredentials, unavailable
}

protocol AuthService {
    func signUp(name: String, email: String, password: String) async throws
    func signIn(email: String, password: String) async throws
    /// `nonce` is the unhashed value whose hash was sent to Apple; `name` is only known the first time.
    func signInWithApple(identityToken: Data?, nonce: String, name: String?) async throws
    func sendPasswordReset(email: String) async throws
}

/// Stands in while no backend is configured. It creates no account, checks no password
/// and sends no email: every well-formed request succeeds. Nothing is stored.
struct PlaceholderAuthService: AuthService {
    func signUp(name: String, email: String, password: String) async throws {}
    func signIn(email: String, password: String) async throws {}
    func signInWithApple(identityToken: Data?, nonce: String, name: String?) async throws {}
    func sendPasswordReset(email: String) async throws {}
}
