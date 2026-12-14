import Foundation

@Observable
final class WelcomeViewModel: AppleSignInHandling {
    var appleNonce = ""
    var errorMessage: LocalizedStringResource?

    let auth: any AuthService
    let session: SessionService

    init(services: AppServices) {
        auth = services.auth
        session = services.session
    }
}
