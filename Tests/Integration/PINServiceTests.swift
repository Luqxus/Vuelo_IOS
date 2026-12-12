import Foundation
import Security
import Testing
@testable import vuelo

/// Against the real Keychain.
struct KeychainPINServiceTests {
    let service = "vuelo.tests.pin." + UUID().uuidString

    private var store: KeychainPINService { KeychainPINService(service: service) }

    private func storedData() -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecReturnData as String: true,
        ]
        var item: CFTypeRef?
        SecItemCopyMatching(query as CFDictionary, &item)
        return item as? Data
    }

    @Test func savesMatchesAndDeletes() throws {
        defer { store.delete() }
        try store.save("123456")
        #expect(store.matches("123456"))
        #expect(!store.matches("123457") && !store.matches("") && !store.matches("1234560"))
        store.delete()
        #expect(!store.matches("123456") && storedData() == nil)
    }

    @Test func savingAgainReplacesThePIN() throws {
        defer { store.delete() }
        try store.save("111111")
        try store.save("222222")
        #expect(store.matches("222222") && !store.matches("111111"))
    }

    @Test func neverStoresThePINItselfAndSaltsEveryTime() throws {
        defer { store.delete() }
        try store.save("123456")
        let first = try #require(storedData())
        try store.save("123456")
        let second = try #require(storedData())
        #expect(first.range(of: Data("123456".utf8)) == nil)
        #expect(first != second)
    }
}
