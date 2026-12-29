import AuthenticationServices
import CryptoKit

/// Shared by the screens that show the Sign in with Apple button.
protocol AppleSignInHandling: AnyObject {
    var auth: any AuthService { get }
    var session: SessionService { get }
    var errorMessage: LocalizedStringResource? { get set }
    var appleNonce: String { get set }
}

extension AppleSignInHandling {
    /// Apple signs a hash of a one-time value into its token; the server is given the value itself,
    /// so a stolen token can't be replayed.
    ///
    /// - Parameter request: The request about to be sent to Apple.
    func prepareAppleSignIn(_ request: ASAuthorizationAppleIDRequest) {
        appleNonce = UUID().uuidString + UUID().uuidString
        request.requestedScopes = [.fullName, .email]
        request.nonce = SHA256.hash(data: Data(appleNonce.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    /// Signs in with what Apple answered, or says that it failed. Cancelling shows no error.
    ///
    /// - Parameter result: Apple's credential, or why there is none.
    func handleAppleSignIn(_ result: Result<ASAuthorizationAppleIDCredential?, any Error>) async {
        errorMessage = nil
        do {
            let credential = try result.get()
            let name = credential?.fullName.map { $0.formatted() }.flatMap { $0.isEmpty ? nil : $0 }
            try await auth.signInWithApple(
                identityToken: credential?.identityToken, nonce: appleNonce, name: name
            )
            session.completeSignIn()
        } catch {
            if (error as? ASAuthorizationError)?.code != .canceled {
                errorMessage = "Sign in with Apple isn't available right now."
            }
        }
    }
}
