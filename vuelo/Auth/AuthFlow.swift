import SwiftUI

struct AuthFlow: View {
    @State private var viewModel: AuthFlowViewModel

    init(viewModel: AuthFlowViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack(path: $viewModel.path) {
            WelcomeView(viewModel: viewModel.welcome(), path: $viewModel.path)
                .navigationDestination(for: AuthRoute.self) { route in
                    switch route {
                    case .signUp: SignUpView(viewModel: viewModel.signUp(), path: $viewModel.path)
                    case .signIn: SignInView(viewModel: viewModel.signIn(), path: $viewModel.path)
                    }
                }
        }
        .tint(.textPrimary)
    }
}

#Preview("Sign up flow", traits: .vuelo) {
    AuthFlow(viewModel: AuthFlowViewModel(services: .preview()))
}
