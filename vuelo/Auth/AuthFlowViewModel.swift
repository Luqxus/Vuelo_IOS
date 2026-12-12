import Foundation

enum AuthRoute: Hashable {
    case signUp, signIn
}

extension [AuthRoute] {
    /// Goes back to `route` if it is already underneath, and pushes it if not.
    mutating func show(_ route: AuthRoute) {
        if let index = firstIndex(of: route) {
            removeSubrange((index + 1)...)
        } else {
            append(route)
        }
    }
}

@Observable
final class AuthFlowViewModel {
    var path: [AuthRoute]

    private let services: AppServices

    init(services: AppServices) {
        self.services = services
        // After "Forgot PIN" the user goes straight to signing in.
        path = services.session.isReauthenticating ? [.signIn] : []
    }

    func welcome() -> WelcomeViewModel { WelcomeViewModel(services: services) }
    func signUp() -> SignUpViewModel { SignUpViewModel(services: services) }
    func signIn() -> SignInViewModel { SignInViewModel(services: services) }
}
