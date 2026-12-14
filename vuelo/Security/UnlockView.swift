import SwiftUI

struct UnlockView: View {
    @State private var viewModel: UnlockViewModel
    @Environment(\.scenePhase) private var scenePhase

    init(viewModel: UnlockViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            unlock
                .hidesNavigationBar()
                .navigationDestination(isPresented: $viewModel.showsForgotPIN) {
                    forgotPIN
                }
        }
        .tint(.textPrimary)
        .task { await viewModel.runCountdown() }
        .task(id: scenePhase) {
            if scenePhase == .active { await viewModel.promptOnce() }
        }
    }

    private var unlock: some View {
        PINScreen(
            title: viewModel.title,
            subtitle: viewModel.subtitle,
            filled: viewModel.filledDots,
            length: viewModel.length,
            message: viewModel.message
        ) { keySize in
            Keypad(
                keySize: keySize,
                accessory: biometricKey,
                onDigit: viewModel.append,
                onDelete: viewModel.deleteLast
            )
            .disabled(viewModel.isLockedOut)
            .opacity(viewModel.isLockedOut ? 0.4 : 1)

            Button("Forgot PIN?") { viewModel.showsForgotPIN = true }
                .buttonStyle(.plain)
                .font(.inter(14, semibold: true, relativeTo: .subheadline))
                .foregroundStyle(.textSecondary)
                .frame(minHeight: 44)
                .padding(.top, 12)
        }
    }

    private var biometricKey: Keypad.Accessory? {
        viewModel.biometry.map { kind in
            Keypad.Accessory(title: "Unlock with \(kind.name)", symbol: kind.symbol) {
                Task { await viewModel.unlockWithBiometrics() }
            }
        }
    }

    private var forgotPIN: some View {
        PromptScreen(
            title: "Forgot your PIN?",
            message: "Sign in again to prove it is you, then choose a new PIN.",
            primaryTitle: "Sign in again",
            primaryAction: viewModel.signInAgain,
            secondaryTitle: "Back to unlock",
            secondaryAction: { viewModel.showsForgotPIN = false },
            isPushed: true
        ) {
            Text("?")
                .font(.custom("SpaceMono-Bold", fixedSize: 74))
        }
    }
}

#Preview("Unlock with Face ID", traits: .vuelo) {
    UnlockView(viewModel: UnlockViewModel(services: .preview(biometry: .faceID)))
}

#Preview("Unlock with Touch ID", traits: .vuelo) {
    UnlockView(viewModel: UnlockViewModel(services: .preview(biometry: .touchID)))
}

#Preview("Unlock with PIN only", traits: .vuelo) {
    UnlockView(viewModel: UnlockViewModel(services: .preview()))
}

#Preview("Wrong PIN", traits: .vuelo) {
    UnlockView(viewModel: UnlockViewModel(services: .preview(biometry: .faceID), entry: "000000", errorMessage: "Wrong PIN. \(2) attempts left."))
}

#Preview("Locked out", traits: .vuelo) {
    UnlockView(viewModel: UnlockViewModel(services: .preview(biometry: .faceID, lockedOut: true)))
}

#Preview("Forgot PIN", traits: .vuelo) {
    UnlockView(viewModel: UnlockViewModel(services: .preview(), showsForgotPIN: true))
}
