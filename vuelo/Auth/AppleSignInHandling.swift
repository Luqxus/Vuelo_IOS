import AuthenticationServices

/// Shared by the screens that show the Sign in with Apple button.
protocol AppleSignInHandling: AnyObject {
    var auth: any AuthService { get }
    var session: SessionService { get }
    var errorMessage: String? { get set }
}

extension AppleSignInHandling {
    func handleAppleSignIn(_ result: Result<ASAuthorization, any Error>) async {
        errorMessage = nil
        do {
            let credential = try result.get().credential as? ASAuthorizationAppleIDCredential
            try await auth.signInWithApple(identityToken: credential?.identityToken)
            session.completeSignIn()
        } catch {
            if (error as? ASAuthorizationError)?.code != .canceled {
                errorMessage = "Sign in with Apple isn't available right now."
            }
        }
    }
}
