import Foundation
import Testing
@testable import vuelo

private final class FakeAccountAPI: AccountAPI {
    var calls: [String] = []
    var hasSession = false
    var createUserFails = false

    func createUser(name: String, email: String, password: String) async throws {
        calls.append("createUser")
        if createUserFails { throw AuthError.emailTaken }
    }

    func createSession(email: String, password: String) async throws {
        calls.append("createSession")
    }

    func createAppleSession(idToken: String, nonce: String, name: String?) async throws {
        calls.append("apple \(idToken) \(nonce) \(name ?? "-")")
    }

    func deleteCurrentSession() async throws {
        calls.append("deleteSession")
        if !hasSession { throw TestFailure() }
    }

    func createRecovery(email: String, url: String) async throws {
        calls.append("recovery \(url)")
    }

    func currentAccount() async throws -> AccountDetails {
        AccountDetails(name: "Ada", email: "ada@example.com")
    }

    func updateName(_ name: String) async throws {
        calls.append("updateName \(name)")
    }
}

struct AppwriteAuthServiceTests {
    private let api = FakeAccountAPI()
    private var service: AppwriteAuthService { AppwriteAuthService(api: api, recoveryURL: "") }

    @Test func signUpCreatesTheAccountThenSignsIn() async throws {
        try await service.signUp(name: "Sam", email: "sam@example.com", password: "longenough")
        #expect(api.calls == ["createUser", "deleteSession", "createSession"])
    }

    @Test func aTakenEmailDoesNotSignIn() async {
        api.createUserFails = true
        await #expect(throws: AuthError.emailTaken) {
            try await service.signUp(name: "Sam", email: "sam@example.com", password: "longenough")
        }
        #expect(api.calls == ["createUser"])
    }

    @Test(arguments: [true, false])
    func signInWorksWithOrWithoutAnOldSession(_ hasSession: Bool) async throws {
        api.hasSession = hasSession
        try await service.signIn(email: "sam@example.com", password: "x")
        #expect(api.calls == ["deleteSession", "createSession"])
    }

    @Test func appleSendsTheTokenWithItsNonce() async throws {
        try await service.signInWithApple(identityToken: Data("token".utf8), nonce: "raw", name: "Sam")
        #expect(api.calls.last == "apple token raw Sam")
    }

    @Test func appleWithoutATokenNeverReachesTheServer() async {
        await #expect(throws: AuthError.badCredentials) {
            try await service.signInWithApple(identityToken: nil, nonce: "raw", name: nil)
        }
        #expect(api.calls.isEmpty)
    }

    @Test func resetNeedsAPageToFinishOn() async throws {
        await #expect(throws: AuthError.unavailable) { try await service.sendPasswordReset(email: "sam@example.com") }
        #expect(api.calls.isEmpty)
        try await AppwriteAuthService(api: api, recoveryURL: "https://example.com/reset")
            .sendPasswordReset(email: "sam@example.com")
        #expect(api.calls == ["recovery https://example.com/reset"])
    }
}

struct SignUpErrorTests {
    let fixture = Fixture()

    @Test func aTakenEmailSaysSo() async {
        fixture.auth.fails = true
        fixture.auth.failure = AuthError.emailTaken
        let viewModel = SignUpViewModel(services: fixture.services)
        viewModel.name = "Sam"
        viewModel.email = "sam@example.com"
        viewModel.password = "longenough"
        await viewModel.submit()
        #expect(viewModel.errorMessage == "An account with this email already exists. Sign in instead.")
    }
}
