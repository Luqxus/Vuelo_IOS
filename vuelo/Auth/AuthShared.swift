import AuthenticationServices
import SwiftUI

extension View {
    /// Keyboard and autofill hints, which only exist on platforms with UIKit.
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

    func nameInput() -> some View {
        #if os(iOS) || os(visionOS)
        self.textContentType(.name).textInputAutocapitalization(.words)
        #else
        self
        #endif
    }

    /// Used for new passwords too. `.newPassword` makes iOS put up its "Use Strong
    /// Password?" sheet after the first character, which takes over the keyboard.
    func passwordInput() -> some View {
        #if os(iOS) || os(visionOS)
        self.textContentType(.password)
        #else
        self
        #endif
    }
}

struct AppleButton: View {
    let onRequest: (ASAuthorizationAppleIDRequest) -> Void
    let onResult: (Result<ASAuthorization, any Error>) async -> Void

    var body: some View {
        SignInWithAppleButton(.continue) { request in
            onRequest(request)
        } onCompletion: { result in
            Task { await onResult(result) }
        }
        .signInWithAppleButtonStyle(.white)
        // Apple sizes the title from the button's height. This gives text like the other buttons';
        // the white around it makes up their height.
        .frame(height: 37)
        .frame(maxWidth: .infinity, minHeight: 52)
        .background(.white, in: .rect(cornerRadius: 12))
        .glassEffect(.clear.interactive(), in: .rect(cornerRadius: 12))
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
                .foregroundStyle(.coral)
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
        .background(.midnightBlack)
    }
}
