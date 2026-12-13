import SwiftUI

struct WelcomeView: View {
    @State private var viewModel: WelcomeViewModel
    @Binding private var path: [AuthRoute]

    init(viewModel: WelcomeViewModel, path: Binding<[AuthRoute]>) {
        _viewModel = State(initialValue: viewModel)
        _path = path
    }

    var body: some View {
        VStack(spacing: 0) {
            Text("VUELO")
                .font(.mono(20, relativeTo: .title3))
                .foregroundStyle(.sunshine)
            Spacer(minLength: 24)
            Image(.globe)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: 260, maxHeight: 260)
                .accessibilityHidden(true)
            Spacer(minLength: 24)
            Group {
                Text("Your gate, your seat,\nyour flight.")
                    .font(.mono(24, relativeTo: .title))
                    .foregroundStyle(.pureWhite)
                Text("Sign in or create an account to begin.")
                    .font(.inter(14, relativeTo: .subheadline))
                    .foregroundStyle(.silverMist)
                    .padding(.top, 6)
            }
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.8)
            Spacer(minLength: 24)
            VStack(spacing: 12) {
                FormError(message: viewModel.errorMessage)
                AppleButton(onRequest: viewModel.prepareAppleSignIn, onResult: viewModel.handleAppleSignIn)
                Button("Continue with email") { path.show(.signUp) }
                    .buttonStyle(.primaryAction)
            }
            LegalText().padding(.top, 24)
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.midnightBlack)
    }
}

#Preview("Welcome", traits: .vuelo) {
    WelcomeView(viewModel: WelcomeViewModel(services: .preview()), path: .constant([]))
}
