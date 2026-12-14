import SwiftUI

struct AccountView: View {
    @Bindable var viewModel: SettingsViewModel

    var body: some View {
        SettingsScreen(title: "Account") {
            Avatar(initials: viewModel.initials, size: 80, font: .mono(20, relativeTo: .title3))
                .frame(maxWidth: .infinity)

            VStack(spacing: 12) {
                InputField(label: "Full name", prompt: Text("Your name"), text: $viewModel.name)
                // Changing the email needs the password and a way to confirm the new address.
                InputField(label: "Email", prompt: Text(verbatim: ""), text: .constant(viewModel.email))
                    .disabled(true)
                    .opacity(0.6)
                Button("Save changes") { Task { await viewModel.saveName() } }
                    .buttonStyle(.primaryAction)
                    .disabled(!viewModel.canSaveName)
                    .opacity(viewModel.canSaveName ? 1 : 0.5)
                if let message = viewModel.saveMessage {
                    LocalizedText(message)
                        .font(.inter(12, relativeTo: .caption))
                        .foregroundStyle(.textSecondary)
                }
            }

            SettingsSection(title: nil) {
                SettingsRow(title: "Delete account", subtitle: "Not available in the app yet.")
            }
        }
        .task { await viewModel.loadAccount() }
    }
}

#Preview("Account", traits: .vuelo) {
    NavigationStack {
        AccountView(viewModel: SettingsViewModel(services: .preview()))
    }
}
