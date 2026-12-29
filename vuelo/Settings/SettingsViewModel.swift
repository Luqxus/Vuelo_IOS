import Foundation
import Observation

@Observable
final class SettingsViewModel {
    var isConfirmingLogOut = false
    private(set) var isLoggingOut = false
    private(set) var biometricsEnabled: Bool

    var name = ""
    private(set) var isSaving = false
    private(set) var saveMessage: LocalizedStringResource?

    @ObservationIgnored private let services: AppServices

    init(services: AppServices) {
        self.services = services
        biometricsEnabled = services.session.biometricsEnabled
        name = services.account.details?.name ?? ""
    }

    /// Nil when this device has neither Face ID nor Touch ID set up.
    var biometryKind: BiometryKind? { services.biometrics.available }
    var language: LanguageSettings { services.language }
    var appearance: AppearanceSettings { services.appearance }
    var email: String { services.account.details?.email ?? "" }
    var initials: String { services.account.initials }

    /// Turning it on asks for Face ID first.
    ///
    /// - Parameter enabled: Whether to unlock with Face ID or Touch ID.
    func setBiometrics(_ enabled: Bool) async {
        if enabled {
            guard let kind = biometryKind else { return }
            let reason: LocalizedStringResource = "Turn on \(kind.name) unlock"
            guard await services.biometrics.authenticate(reason: reason.string(in: language.locale)) else { return }
        }
        services.session.setBiometricsEnabled(enabled)
        biometricsEnabled = enabled
    }

    /// Makes the view model for choosing a new PIN.
    ///
    /// - Returns: A new view model.
    func changePIN() -> PINSetupViewModel { PINSetupViewModel(session: services.session) }

    /// The same way back as "Forgot PIN": sign in, then choose a new one.
    func resetPIN() { services.session.requireSignIn() }

    var canSaveName: Bool {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return !isSaving && !trimmed.isEmpty && trimmed != services.account.details?.name
    }

    /// Fetches the name and email. A name being typed is left alone.
    func loadAccount() async {
        let shown = services.account.details?.name ?? ""
        await services.account.refresh()
        // Don't overwrite what the person has started typing.
        if name == shown { name = services.account.details?.name ?? "" }
    }

    /// Saves the name that was typed, and says whether it worked.
    func saveName() async {
        guard canSaveName else { return }
        isSaving = true
        defer { isSaving = false }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            try await services.account.rename(to: trimmed)
            name = trimmed
            saveMessage = "Saved."
        } catch {
            saveMessage = "Couldn't save. Check your connection and try again."
        }
    }

    /// Backs up the passes that are waiting, and then signs out.
    func logOut() async {
        guard !isLoggingOut else { return }
        isLoggingOut = true
        defer { isLoggingOut = false }
        // Anything not yet backed up goes now, while the session still exists.
        await services.passes.sync()
        try? await services.auth.signOut()
        services.account.forget()
        services.session.signOut()
    }
}
