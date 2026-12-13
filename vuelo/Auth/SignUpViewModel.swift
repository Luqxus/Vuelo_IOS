import Foundation

@Observable
final class SignUpViewModel: AppleSignInHandling {
    var appleNonce = ""
    var name = ""
    var email = ""
    var password = ""
    var errorMessage: String?
    private(set) var isWorking = false
    private var submitted = false

    let auth: any AuthService
    let session: SessionService

    init(services: AppServices) {
        auth = services.auth
        session = services.session
    }

    var nameError: String? { submitted ? Validation.nameError(name) : nil }
    var emailError: String? { submitted ? Validation.emailError(email) : nil }
    var passwordError: String? { submitted ? Validation.newPasswordError(password) : nil }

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
