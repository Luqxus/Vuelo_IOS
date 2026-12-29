import AuthenticationServices
import SwiftUI

extension View {
    /// Sets a field up for an email address. Keyboard and autofill hints only exist on platforms with UIKit.
    ///
    /// - Returns: The field with its hints.
    func emailInput() -> some View {
        #if os(iOS) || os(visionOS)
        self.keyboardType(.emailAddress)
            .textContentType(.emailAddress)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
        #else
        self.autocorrectionDisabled()
        #endif
    }

    /// Sets a field up for a person's name. Keyboard and autofill hints only exist on platforms with UIKit.
    ///
    /// - Returns: The field with its hints.
    func nameInput() -> some View {
        #if os(iOS) || os(visionOS)
        self.textContentType(.name).textInputAutocapitalization(.words)
        #else
        self
        #endif
    }

    /// Used for new passwords too. `.newPassword` makes iOS put up its "Use Strong
    /// Password?" sheet after the first character, which takes over the keyboard.
    ///
    /// - Returns: The field with its hints.
    func passwordInput() -> some View {
        #if os(iOS) || os(visionOS)
        self.textContentType(.password)
        #else
        self
        #endif
    }
}

/// A solid black button that starts Sign in with Apple.
struct AppleButton: View {
    let onRequest: (ASAuthorizationAppleIDRequest) -> Void
    let onResult: (Result<ASAuthorizationAppleIDCredential?, any Error>) async -> Void

    @Environment(\.authorizationController) private var authorizationController

    var body: some View {
        Button {
            Task { await signIn() }
        } label: {
            // Apple's logo and the system font, as its button guidelines ask.
            Label("Continue with Apple", systemImage: "apple.logo")
                .font(.system(.body, weight: .semibold))
                .foregroundStyle(.white)
                // The same size and corners as `GlassActionButton`.
                .frame(maxWidth: .infinity, minHeight: 64)
                .background(.black, in: .rect(cornerRadius: 24))
                .contentShape(.rect(cornerRadius: 24))
        }
        .buttonStyle(.plain)
    }

    /// Asks Apple to sign the person in, and passes on what it answers.
    private func signIn() async {
        let request = ASAuthorizationAppleIDProvider().createRequest()
        onRequest(request)
        do {
            let result = try await authorizationController.performRequest(request)
            let credential: ASAuthorizationAppleIDCredential? = if case .appleID(let apple) = result { apple } else { nil }
            await onResult(.success(credential))
        } catch {
            await onResult(.failure(error))
        }
    }
}

struct LegalText: View {
    @State private var showsTerms = false

    var body: some View {
        Button("By continuing you agree to our Terms and Privacy Policy.") { showsTerms = true }
            .buttonStyle(.plain)
            .font(.inter(11, relativeTo: .caption2))
            .foregroundStyle(.steelGray)
            .multilineTextAlignment(.center)
            .sheet(isPresented: $showsTerms) { TermsView() }
    }
}

struct FormError: View {
    let message: LocalizedStringResource?

    var body: some View {
        if let message {
            LocalizedText(message)
                .font(.inter(13, relativeTo: .footnote))
                .foregroundStyle(.alertText)
                .frame(maxWidth: .infinity)
        }
    }
}

/// Scrolls when the keyboard or large text needs it, and otherwise keeps `footer` at the bottom.
struct AuthScreen<Content: View, Footer: View>: View {
    @ViewBuilder var content: Content
    @ViewBuilder var footer: Footer

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 0) { content }
                    Spacer(minLength: 24)
                    footer
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
                .frame(minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
        }
        .background(.screenBackground)
    }
}
