import Appwrite
import AppwriteEnums
import AppwriteModels
import Foundation

struct AppwriteAccount: AccountAPI {
    let account: Appwrite.Account

    init(client: Client) {
        account = Appwrite.Account(client)
    }

    /// Creates an account.
    ///
    /// - Parameters:
    ///   - name: The person's name.
    ///   - email: Their email address.
    ///   - password: The password they chose.
    func createUser(name: String, email: String, password: String) async throws {
        try await translating { _ = try await account.create(userId: ID.unique(), email: email, password: password, name: name) }
    }

    /// Signs in with an email address and password.
    ///
    /// - Parameters:
    ///   - email: The account's email address.
    ///   - password: Its password.
    func createSession(email: String, password: String) async throws {
        try await translating { _ = try await account.createEmailPasswordSession(email: email, password: password) }
    }

    /// Signs in with Apple, which creates the account the first time.
    ///
    /// - Parameters:
    ///   - idToken: The token Apple signed.
    ///   - nonce: The one-time value whose hash is in the token.
    ///   - name: The person's name, which Apple gives only the first time.
    func createAppleSession(idToken: String, nonce: String, name: String?) async throws {
        try await translating {
            _ = try await account.createIdTokenSession(provider: .apple, idToken: idToken, nonce: nonce, name: name)
        }
    }

    /// Signs out on this phone.
    func deleteCurrentSession() async throws {
        _ = try await account.deleteSession(sessionId: "current")
    }

    /// Sends a password reset email.
    ///
    /// - Parameters:
    ///   - email: The account's email address.
    ///   - url: The web page where the reset finishes.
    func createRecovery(email: String, url: String) async throws {
        try await translating { _ = try await account.createRecovery(email: email, url: url) }
    }

    /// Fetches the account that is signed in.
    ///
    /// - Returns: Its name and email.
    func currentAccount() async throws -> AccountDetails {
        let user = try await account.get()
        return AccountDetails(name: user.name, email: user.email)
    }

    /// Changes the account's name.
    ///
    /// - Parameter name: The new name.
    func updateName(_ name: String) async throws {
        try await translating { _ = try await account.updateName(name: name) }
    }

    /// Runs a request, and turns the Appwrite errors the app explains into its own.
    ///
    /// - Parameter work: The request.
    /// - Returns: What the request returned.
    private func translating<Value>(_ work: () async throws -> Value) async throws -> Value {
        do {
            return try await work()
        } catch let error as AppwriteError {
            switch error.type {
            case "user_already_exists": throw AuthError.emailTaken
            case "user_invalid_credentials": throw AuthError.badCredentials
            default: throw error
            }
        }
    }
}
