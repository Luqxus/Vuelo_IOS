import Foundation

@Observable
final class WelcomeViewModel: AppleSignInHandling {
    var errorMessage: String?

    let auth: any AuthService
    let session: SessionService

    init(services: AppServices) {
        auth = services.auth
        session = services.session
    }
}
