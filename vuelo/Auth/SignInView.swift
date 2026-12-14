import SwiftUI

struct SignInView: View {
    @State private var viewModel: SignInViewModel
    @Binding private var path: [AuthRoute]

    init(viewModel: SignInViewModel, path: Binding<[AuthRoute]>) {
        _viewModel = State(initialValue: viewModel)
        _path = path
    }

    var body: some View {
        AuthScreen {
            VStack(alignment: .leading, spacing: 8) {
                SplitFlapWord(word: "SIGN")
                SplitFlapWord(word: "IN", tone: .sunshine)
            }
            .padding(.top, 8)
            Text("Sign in to see your next flight.")
                .font(.inter(15, relativeTo: .subheadline))
                .foregroundStyle(.silverMist)
                .padding(.top, 20)
            VStack(spacing: 12) {
                InputField(label: "Email", prompt: Text(verbatim: "you@example.com"), text: $viewModel.email,
                           error: viewModel.emailError)
                    .emailInput()
                InputField(label: "Password", prompt: Text("Your password"), text: $viewModel.password, isSecure: true,
                           error: viewModel.passwordError)
                    .passwordInput()
            }
            .padding(.top, 24)
            Button("Forgot password?") { viewModel.showsReset = true }
                .buttonStyle(.plain)
                .font(.inter(13, semibold: true, relativeTo: .footnote))
                .foregroundStyle(.sunshine)
                .frame(maxWidth: .infinity, minHeight: 36, alignment: .trailing)
            VStack(spacing: 16) {
                FormError(message: viewModel.errorMessage)
                Button("Sign in", action: { Task { await viewModel.submit() } })
                    .buttonStyle(.primaryAction)
                    .disabled(viewModel.isWorking)
                OrDivider()
                AppleButton(onRequest: viewModel.prepareAppleSignIn, onResult: viewModel.handleAppleSignIn)
            }
        } footer: {
            HStack(spacing: 6) {
                Text("New here?")
                    .font(.inter(13, relativeTo: .footnote))
                    .foregroundStyle(.silverMist)
                Button("Create an account") { path.show(.signUp) }
                    .buttonStyle(.plain)
                    .font(.inter(13, semibold: true, relativeTo: .footnote))
                    .foregroundStyle(.sunshine)
            }
        }
        .sheet(isPresented: $viewModel.showsReset) {
            ForgotPasswordView(viewModel: viewModel.forgotPassword())
        }
    }
}

#Preview("Sign in", traits: .vuelo) {
    NavigationStack {
        SignInView(viewModel: SignInViewModel(services: .preview()), path: .constant([.signIn]))
    }
}
