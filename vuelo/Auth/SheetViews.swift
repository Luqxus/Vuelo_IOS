import SwiftUI

private struct SheetScreen<Content: View>: View {
    let title: LocalizedStringKey?
    var detents: Set<PresentationDetent> = [.medium, .large]
    @ViewBuilder var content: Content

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                content
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(24)
            }
            .toolbar {
                ToolbarItem(placement: .principal) {
                    if let title { Text(title).font(.mono(15, relativeTo: .headline)) }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
            #if os(iOS) || os(visionOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
        }
        .tint(.textPrimary)
        .presentationDetents(detents)
    }
}

struct ForgotPasswordView: View {
    @State private var viewModel: ForgotPasswordViewModel

    @Environment(\.dismiss) private var dismiss

    init(viewModel: ForgotPasswordViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        // Full height, so the keyboard doesn't move the button as it is tapped.
        SheetScreen(title: viewModel.sent ? nil : "Forgot password", detents: [.large]) {
            if viewModel.sent {
                VStack(spacing: 0) {
                    Image(.icShieldTick)
                        .resizable()
                        .frame(width: 60, height: 60)
                        .foregroundStyle(.midnightBlack)
                        .frame(width: 120, height: 120)
                        .background(Color("Mint"), in: .circle)
                        .padding(.top, 60)
                        .accessibilityHidden(true)
                    Text("Check your email")
                        .font(.mono(24, relativeTo: .title2))
                        .foregroundStyle(.textPrimary)
                        .padding(.top, 32)
                    Text("If an account exists for that address, a reset link is on its way.")
                        .font(.inter(14, relativeTo: .subheadline))
                        .foregroundStyle(.textSecondary)
                        .padding(.top, 8)
                    Button("Back to sign in") { dismiss() }
                        .buttonStyle(.primaryAction)
                        .padding(.top, 46)
                }
                .multilineTextAlignment(.center)
            } else {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Enter your email and we will send you a link to set a new password.")
                        .font(.inter(14, relativeTo: .subheadline))
                        .foregroundStyle(.textSecondary)
                    InputField(label: "Email", prompt: Text(verbatim: "you@example.com"), text: $viewModel.email,
                               error: viewModel.emailError)
                        .emailInput()
                    FormError(message: viewModel.errorMessage)
                    Button("Send reset link", action: { Task { await viewModel.submit() } })
                        .buttonStyle(.primaryAction)
                }
            }
        }
    }
}

struct TermsView: View {
    var body: some View {
        SheetScreen(title: "Terms and privacy") {
            VStack(alignment: .leading, spacing: 16) {
                Text("Placeholder. Replace with your reviewed legal text.")
                    .font(.inter(12, semibold: true, relativeTo: .caption))
                    .foregroundStyle(.coral)
                section("Terms and conditions")
                section("Privacy policy")
            }
        }
    }

    /// A heading over grey bars, standing in for text that isn't written yet.
    ///
    /// - Parameter title: The heading.
    /// - Returns: The section.
    private func section(_ title: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.mono(13, relativeTo: .headline)).foregroundStyle(.textPrimary)
            ForEach(0..<8, id: \.self) { line in
                Capsule()
                    .fill(.hairline)
                    .frame(maxWidth: line == 7 ? 210 : .infinity)
                    .frame(height: 8)
            }
        }
        .padding(.bottom, 24)
    }
}

#Preview("Forgot password", traits: .vuelo) {
    ForgotPasswordView(viewModel: ForgotPasswordViewModel(auth: PlaceholderAuthService()))
}

#Preview("Check your email", traits: .vuelo) {
    ForgotPasswordView(viewModel: ForgotPasswordViewModel(email: "you@example.com", sent: true, auth: PlaceholderAuthService()))
}

#Preview("Terms and privacy", traits: .vuelo) {
    TermsView()
}
