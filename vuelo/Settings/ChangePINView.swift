import SwiftUI

/// A new PIN, entered twice.
struct ChangePINView: View {
    @State private var viewModel: PINSetupViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    init(viewModel: PINSetupViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        SettingsScreen(title: "Change PIN") {
            VStack(spacing: 0) {
                (viewModel.confirming ? Text("Confirm your new PIN") : Text("Enter your new PIN"))
                    .font(.mono(20, relativeTo: .title3))
                    .foregroundStyle(.pureWhite)
                LocalizedText(viewModel.errorMessage ?? "6 digits")
                    .font(.inter(14, relativeTo: .subheadline))
                    .foregroundStyle(viewModel.errorMessage == nil ? .silverMist : .coral)
                    .padding(.top, 12)
                PINDots(filled: viewModel.entry.count, length: viewModel.length)
                    .padding(.top, 28)
                Keypad(keyColor: .charcoal, onDigit: viewModel.append, onDelete: viewModel.deleteLast)
                    .padding(.top, 70)
            }
            .frame(maxWidth: .infinity)
        }
        .onChange(of: viewModel.isSaved) { _, saved in
            if saved { dismiss() }
        }
        .onChange(of: viewModel.errorMessage) { _, message in
            if let message { AccessibilityNotification.Announcement(message.string(in: locale)).post() }
        }
    }
}

#Preview("Change PIN", traits: .vuelo) {
    NavigationStack {
        ChangePINView(viewModel: PINSetupViewModel(entry: "123", session: AppServices.preview().session))
    }
}
