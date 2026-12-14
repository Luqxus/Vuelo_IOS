import Appwrite
import AppwriteEnums
import AppwriteModels
import Foundation

struct AppwriteAccount: AccountAPI {
    let account: Appwrite.Account

    init(client: Client) {
        account = Appwrite.Account(client)
    }

    func createUser(name: String, email: String, password: String) async throws {
        try await translating { _ = try await account.create(userId: ID.unique(), email: email, password: password, name: name) }
    }

    func createSession(email: String, password: String) async throws {
        try await translating { _ = try await account.createEmailPasswordSession(email: email, password: password) }
    }

    func createAppleSession(idToken: String, nonce: String, name: String?) async throws {
        try await translating {
            _ = try await account.createIdTokenSession(provider: .apple, idToken: idToken, nonce: nonce, name: name)
        }
    }

    func deleteCurrentSession() async throws {
        _ = try await account.deleteSession(sessionId: "current")
    }

    func createRecovery(email: String, url: String) async throws {
        try await translating { _ = try await account.createRecovery(email: email, url: url) }
    }

    func currentAccount() async throws -> AccountDetails {
        let user = try await account.get()
        return AccountDetails(name: user.name, email: user.email)
    }

    func updateName(_ name: String) async throws {
        try await translating { _ = try await account.updateName(name: name) }
    }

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
