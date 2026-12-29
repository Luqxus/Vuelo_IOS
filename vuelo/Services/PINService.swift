import CommonCrypto
import Foundation
import Security

protocol PINService {
    /// Saves a PIN, in place of any other.
    ///
    /// - Parameter pin: The PIN's digits.
    func save(_ pin: String) throws

    /// Checks a PIN.
    ///
    /// - Parameter pin: The digits typed.
    /// - Returns: Whether it is the saved one. False if there is none.
    func matches(_ pin: String) -> Bool

    /// Forgets the PIN.
    func delete()
}

/// Keeps a salted PBKDF2 hash of the PIN in the Keychain. The PIN itself is never stored.
struct KeychainPINService: PINService {
    enum Failure: Error {
        case hashing
        case keychain(OSStatus)
    }

    private static let saltLength = 16
    private static let hashLength = 32
    private static let rounds: UInt32 = 200_000

    var service = (Bundle.main.bundleIdentifier ?? "vuelo") + ".pin"

    private var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service]
    }

    /// Saves a salted hash of the PIN in the keychain, which never leaves this phone.
    ///
    /// - Parameter pin: The PIN's digits.
    func save(_ pin: String) throws {
        var salt = Data(count: Self.saltLength)
        let status = salt.withUnsafeMutableBytes {
            SecRandomCopyBytes(kSecRandomDefault, Self.saltLength, $0.baseAddress!)
        }
        guard status == errSecSuccess else { throw Failure.keychain(status) }

        var item = query
        item[kSecValueData as String] = try salt + hash(pin, salt: salt)
        item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        delete()
        let result = SecItemAdd(item as CFDictionary, nil)
        guard result == errSecSuccess else { throw Failure.keychain(result) }
    }

    /// Checks a PIN against the saved hash. Takes as long whichever digit is wrong.
    ///
    /// - Parameter pin: The digits typed.
    /// - Returns: Whether it is the saved one. False if there is none.
    func matches(_ pin: String) -> Bool {
        var request = query
        request[kSecReturnData as String] = true
        var item: CFTypeRef?
        guard SecItemCopyMatching(request as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data, data.count == Self.saltLength + Self.hashLength,
              let attempt = try? hash(pin, salt: data.prefix(Self.saltLength)) else { return false }
        return zip(attempt, data.suffix(Self.hashLength)).reduce(0) { $0 | ($1.0 ^ $1.1) } == 0
    }

    /// Removes the PIN from the keychain.
    func delete() {
        SecItemDelete(query as CFDictionary)
    }

    /// Hashes a PIN slowly, which makes guessing it expensive.
    ///
    /// - Parameters:
    ///   - pin: The PIN's digits.
    ///   - salt: Random data that makes equal PINs hash differently.
    /// - Returns: The hash.
    private func hash(_ pin: String, salt: Data) throws -> Data {
        var output = [UInt8](repeating: 0, count: Self.hashLength)
        let salt = [UInt8](salt)
        let status = CCKeyDerivationPBKDF(
            CCPBKDFAlgorithm(kCCPBKDF2), pin, pin.utf8.count, salt, salt.count,
            CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), Self.rounds, &output, output.count
        )
        guard status == kCCSuccess else { throw Failure.hashing }
        return Data(output)
    }
}
