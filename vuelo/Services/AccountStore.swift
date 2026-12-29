import Foundation
import Observation

/// The signed-in person's details, remembered so they show without a connection.
@Observable
final class AccountStore {
    private static let key = "accountDetails"

    private(set) var details: AccountDetails?

    @ObservationIgnored private let auth: any AuthService
    @ObservationIgnored private let defaults: UserDefaults?

    /// Without `defaults` nothing is kept after the app closes, as in previews.
    init(auth: any AuthService = PlaceholderAuthService(), defaults: UserDefaults? = nil,
         details: AccountDetails? = nil) {
        self.auth = auth
        self.defaults = defaults
        self.details = details ?? defaults?.data(forKey: Self.key)
            .flatMap { try? JSONDecoder().decode(AccountDetails.self, from: $0) }
    }

    /// Up to two letters: the first of the first and last words of the name, or of the email.
    var initials: String {
        guard let details else { return "" }
        let words = details.name.split(whereSeparator: \.isWhitespace)
        let ends = words.count > 1 ? [words.first, words.last].compactMap { $0 } : Array(words)
        let letters = ends.compactMap(\.first)
        return String(letters.isEmpty ? Array(details.email.prefix(1)) : letters).uppercased()
    }

    /// Leaves what is remembered if the account can't be reached.
    func refresh() async {
        guard let fetched = try? await auth.account() else { return }
        remember(fetched)
    }

    /// Changes the person's name in the account and on the phone.
    ///
    /// - Parameter name: The new name.
    func rename(to name: String) async throws {
        try await auth.updateName(name)
        guard var updated = details else { return await refresh() }
        updated.name = name
        remember(updated)
    }

    /// Someone else may be signing in.
    func forget() {
        details = nil
        defaults?.removeObject(forKey: Self.key)
    }

    /// Keeps the details on the phone, so they show without a connection.
    ///
    /// - Parameter new: The details to keep.
    private func remember(_ new: AccountDetails) {
        details = new
        defaults?.set(try? JSONEncoder().encode(new), forKey: Self.key)
    }
}
