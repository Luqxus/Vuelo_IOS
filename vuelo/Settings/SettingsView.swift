import SwiftUI

struct SettingsView: View {
    @State private var viewModel: SettingsViewModel
    @State private var shown: Route?
    @Environment(\.dismiss) private var dismiss

    enum Route: Identifiable {
        case language, changePIN, resetPIN, privacy, terms, account
        var id: Self { self }
    }

    init(viewModel: SettingsViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            SettingsScreen(title: "Settings") {
                preferences
                security
                legal
                account
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .tint(.pureWhite)
        .presentationDetents([.large])
        .preferredColorScheme(.dark)
        .sheet(item: $shown) { route in
            ClosableSheet { destination(route) }
        }
    }

    /// Appearance and notifications are not built yet, so they say so and can't be tapped.
    private var preferences: some View {
        SettingsSection(title: "Preferences", dot: .coral) {
            Button { shown = .language } label: {
                SettingsRow(title: Text("Language"), subtitle: languageName) { Chevron() }
            }
            .buttonStyle(.plain)
            SettingsRow(title: "Appearance", subtitle: "Dark only for now")
            SettingsRow(title: "Notifications", subtitle: "Flight alerts are coming soon")
        }
    }

    private var languageName: Text {
        viewModel.language.chosen.map { Text(verbatim: $0.name) } ?? Text("System default")
    }

    private var security: some View {
        SettingsSection(title: "Security", dot: .skyBlue) {
            if let kind = viewModel.biometryKind {
                Toggle(isOn: Binding(
                    get: { viewModel.biometricsEnabled },
                    set: { enabled in Task { await viewModel.setBiometrics(enabled) } }
                )) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(kind.name) unlock")
                            .font(.mono(14, relativeTo: .subheadline))
                            .foregroundStyle(.pureWhite)
                        Text("Unlock the app with \(kind.name).")
                            .font(.inter(11, relativeTo: .caption2))
                            .foregroundStyle(.silverMist)
                    }
                    Spacer(minLength: 0)
                }
                .toggleStyle(BoardToggleStyle())
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            link(.changePIN, "Change PIN", "Choose a new 6-digit PIN.")
            link(.resetPIN, "Reset PIN", "Sign in again to set a new PIN.")
        }
    }

    private var legal: some View {
        SettingsSection(title: "Legal", dot: Color("Mint")) {
            link(.privacy, "Privacy policy", "What we collect and how it is used.")
            link(.terms, "Terms and conditions", "The rules for using Vuelo.")
        }
    }

    private var account: some View {
        SettingsSection(title: "Account") {
            link(.account, "Account", "Your details.")
            Button { viewModel.isConfirmingLogOut = true } label: {
                SettingsRow(title: "Log out")
            }
            .buttonStyle(.plain)
            .disabled(viewModel.isLoggingOut)
            // On the row itself, so the dialog opens beside it.
            .confirmationDialog("Log out of Vuelo?", isPresented: $viewModel.isConfirmingLogOut, titleVisibility: .visible) {
                Button("Log out", role: .destructive) { Task { await viewModel.logOut() } }
                    .accessibilityIdentifier("confirmLogOut")
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("You will need to sign in again.")
            }
        }
    }

    private func link(_ route: Route, _ title: LocalizedStringKey, _ subtitle: LocalizedStringKey) -> some View {
        Button { shown = route } label: {
            SettingsRow(title: title, subtitle: subtitle) { Chevron() }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private func destination(_ route: Route) -> some View {
        switch route {
        case .language: LanguageView(settings: viewModel.language)
        case .changePIN: ChangePINView(viewModel: viewModel.changePIN())
        case .resetPIN: ResetPINView(onContinue: viewModel.resetPIN)
        case .privacy: LegalPage.privacy
        case .terms: LegalPage.terms
        case .account: AccountView(viewModel: viewModel)
        }
    }
}

#Preview("Settings", traits: .vuelo) {
    SettingsView(viewModel: SettingsViewModel(services: .preview(biometry: .faceID)))
}
