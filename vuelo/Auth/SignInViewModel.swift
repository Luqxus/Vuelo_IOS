import Foundation

@Observable
final class SignInViewModel: AppleSignInHandling {
    var appleNonce = ""
    var email = ""
    var password = ""
    var errorMessage: LocalizedStringResource?
    var showsReset = false
    private(set) var isWorking = false
    private var submitted = false

    let auth: any AuthService
    let session: SessionService

    init(services: AppServices) {
        auth = services.auth
        session = services.session
    }

    var emailError: LocalizedStringResource? { submitted ? Validation.emailError(email) : nil }
    var passwordError: LocalizedStringResource? { submitted && password.isEmpty ? "Enter your password." : nil }

    func forgotPassword() -> ForgotPasswordViewModel {
        ForgotPasswordViewModel(email: email, auth: auth)
    }

    func submit() async {
        submitted = true
        errorMessage = nil
        guard !isWorking, emailError == nil, passwordError == nil else { return }
        isWorking = true
        defer { isWorking = false }
        do {
            try await auth.signIn(email: Validation.trimmed(email), password: password)
            session.completeSignIn()
        } catch {
            errorMessage = "We couldn't sign you in. Check your details and try again."
        }
    }
}
