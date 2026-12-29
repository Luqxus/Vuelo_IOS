import Foundation

@Observable
final class SignUpViewModel: AppleSignInHandling {
    var appleNonce = ""
    var name = ""
    var email = ""
    var password = ""
    var errorMessage: LocalizedStringResource?
    private(set) var isWorking = false
    private var submitted = false

    let auth: any AuthService
    let session: SessionService

    init(services: AppServices) {
        auth = services.auth
        session = services.session
    }

    var nameError: LocalizedStringResource? { submitted ? Validation.nameError(name) : nil }
    var emailError: LocalizedStringResource? { submitted ? Validation.emailError(email) : nil }
    var passwordError: LocalizedStringResource? { submitted ? Validation.newPasswordError(password) : nil }

    /// Creates the account and signs in, if every field is valid.
    func submit() async {
        submitted = true
        errorMessage = nil
        guard !isWorking, nameError == nil, emailError == nil, passwordError == nil else { return }
        isWorking = true
        defer { isWorking = false }
        do {
            try await auth.signUp(name: Validation.trimmed(name), email: Validation.trimmed(email), password: password)
            session.completeSignIn()
        } catch AuthError.emailTaken {
            errorMessage = "An account with this email already exists. Sign in instead."
        } catch {
            errorMessage = "We couldn't create your account. Try again."
        }
    }
}
