import SwiftUI

struct PINSetupView: View {
    @State private var viewModel: PINSetupViewModel

    init(viewModel: PINSetupViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            step(confirming: false)
                .hidesNavigationBar()
                .navigationDestination(isPresented: isConfirming) {
                    step(confirming: true)
                }
        }
        .tint(.textPrimary)
    }

    /// Going back from the second screen starts over.
    private var isConfirming: Binding<Bool> {
        Binding(
            get: { viewModel.confirming },
            set: { if !$0 { viewModel.startOver() } }
        )
    }

    /// One of the two screens for choosing a PIN.
    ///
    /// - Parameter confirming: True for the screen that asks for the PIN again.
    /// - Returns: The screen.
    private func step(confirming: Bool) -> some View {
        // The screen sliding out keeps a full row of dots.
        PINScreen(
            title: confirming ? "Confirm your PIN" : "Create your PIN",
            subtitle: confirming ? "Enter the same 6 digits again." : "You will use it to open Vuelo.",
            filled: viewModel.confirming == confirming ? viewModel.entry.count : viewModel.length,
            length: viewModel.length,
            message: viewModel.confirming == confirming ? viewModel.errorMessage : nil,
            showsBrand: !confirming
        ) { keySize in
            Keypad(keySize: keySize, onDigit: viewModel.append, onDelete: viewModel.deleteLast)
            Text("Choose 6 digits. This step is required.")
                .font(.inter(13, relativeTo: .footnote))
                .foregroundStyle(.textSecondary)
                .padding(.top, 24)
                .opacity(confirming ? 0 : 1)
        }
    }
}

#Preview("Create PIN", traits: .vuelo) {
    PINSetupView(viewModel: PINSetupViewModel(entry: "123", session: AppServices.preview().session))
}

#Preview("Confirm PIN", traits: .vuelo) {
    PINSetupView(viewModel: PINSetupViewModel(firstPIN: "123456", entry: "1234", session: AppServices.preview().session))
}

#Preview("PINs do not match", traits: .vuelo) {
    PINSetupView(viewModel: PINSetupViewModel(firstPIN: "123456", entry: "654321", errorMessage: "PINs do not match. Try again.", session: AppServices.preview().session))
}
