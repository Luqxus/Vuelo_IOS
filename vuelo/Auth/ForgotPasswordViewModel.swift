import Foundation

@Observable
final class ForgotPasswordViewModel {
    var email: String
    private(set) var sent: Bool
    private(set) var errorMessage: LocalizedStringResource?
    private var submitted = false
    private var isWorking = false

    private let auth: any AuthService

    init(email: String = "", sent: Bool = false, auth: any AuthService) {
        self.email = email
        self.sent = sent
        self.auth = auth
    }

    var emailError: LocalizedStringResource? { submitted ? Validation.emailError(email) : nil }

    /// Sends the password reset email, if the address is valid.
    func submit() async {
        submitted = true
        errorMessage = nil
        guard !isWorking, emailError == nil else { return }
        isWorking = true
        defer { isWorking = false }
        do {
            try await auth.sendPasswordReset(email: Validation.trimmed(email))
            sent = true
        } catch {
            errorMessage = "We couldn't send the link. Try again."
        }
    }
}
