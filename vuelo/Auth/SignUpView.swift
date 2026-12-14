import SwiftUI

struct SignUpView: View {
    @State private var viewModel: SignUpViewModel
    @Binding private var path: [AuthRoute]

    init(viewModel: SignUpViewModel, path: Binding<[AuthRoute]>) {
        _viewModel = State(initialValue: viewModel)
        _path = path
    }

    var body: some View {
        AuthScreen {
            VStack(alignment: .leading, spacing: 8) {
                SplitFlapWord(word: "JOIN")
                SplitFlapWord(word: "VUELO", tone: .sunshine)
            }
            .padding(.top, 8)
            Text("Your tickets will be waiting.")
                .font(.inter(15, relativeTo: .subheadline))
                .foregroundStyle(.silverMist)
                .padding(.top, 20)
            VStack(spacing: 12) {
                InputField(label: "Full name", prompt: Text("Your name"), text: $viewModel.name,
                           error: viewModel.nameError)
                    .nameInput()
                InputField(label: "Email", prompt: Text(verbatim: "you@example.com"), text: $viewModel.email,
                           error: viewModel.emailError)
                    .emailInput()
                InputField(label: "Password", prompt: Text("At least 8 characters"), text: $viewModel.password, isSecure: true,
                           error: viewModel.passwordError)
                    .passwordInput()
            }
            .padding(.top, 24)
            VStack(spacing: 16) {
                FormError(message: viewModel.errorMessage)
                Button("Create account", action: { Task { await viewModel.submit() } })
                    .buttonStyle(.primaryAction)
                    .disabled(viewModel.isWorking)
                OrDivider()
                AppleButton(onRequest: viewModel.prepareAppleSignIn, onResult: viewModel.handleAppleSignIn)
                LegalText()
            }
            .padding(.top, 20)
        } footer: {
            HStack(spacing: 6) {
                Text("Already have an account?")
                    .font(.inter(13, relativeTo: .footnote))
                    .foregroundStyle(.silverMist)
                Button("Sign in") { path.show(.signIn) }
                    .buttonStyle(.plain)
                    .font(.inter(13, semibold: true, relativeTo: .footnote))
                    .foregroundStyle(.sunshine)
            }
        }
    }
}

#Preview("Sign up", traits: .vuelo) {
    NavigationStack {
        SignUpView(viewModel: SignUpViewModel(services: .preview()), path: .constant([.signUp]))
    }
}
