import SwiftUI

/// Leads to the sign-in screen, which also offers Sign in with Apple.
struct ResetPINView: View {
    let onContinue: () -> Void

    var body: some View {
        SettingsScreen(title: "Reset PIN") {
            Text("Sign in again to confirm it is you. Then you can set a new PIN.")
                .font(.inter(14, relativeTo: .subheadline))
                .foregroundStyle(.textSecondary)
            Button("Sign in and continue", action: onContinue)
                .buttonStyle(.primaryAction)
        }
    }
}

#Preview("Reset PIN", traits: .vuelo) {
    NavigationStack { ResetPINView(onContinue: {}) }
}
