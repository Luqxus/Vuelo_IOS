import Foundation

enum AuthRoute: Hashable {
    case signUp, signIn
}

extension [AuthRoute] {
    /// Goes back to `route` if it is already underneath, and pushes it if not.
    ///
    /// - Parameter route: The screen to show.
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

    /// Makes the welcome screen's view model.
    ///
    /// - Returns: A new view model.
    func welcome() -> WelcomeViewModel { WelcomeViewModel(services: services) }

    /// Makes the sign up screen's view model.
    ///
    /// - Returns: A new view model.
    func signUp() -> SignUpViewModel { SignUpViewModel(services: services) }

    /// Makes the sign in screen's view model.
    ///
    /// - Returns: A new view model.
    func signIn() -> SignInViewModel { SignInViewModel(services: services) }
}
