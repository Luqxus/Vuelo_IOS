import LocalAuthentication

enum BiometryKind {
    case faceID, touchID, opticID

    var name: String {
        switch self {
        case .faceID: "Face ID"
        case .touchID: "Touch ID"
        case .opticID: "Optic ID"
        }
    }

    var symbol: String {
        switch self {
        case .faceID: "faceid"
        case .touchID: "touchid"
        case .opticID: "opticid"
        }
    }
}

protocol BiometricsService {
    /// The biometry this device has set up, or nil when there is none to offer.
    var available: BiometryKind? { get }

    /// Asks for Face ID or Touch ID.
    ///
    /// - Parameter reason: Why, as shown to the person.
    /// - Returns: Whether it succeeded.
    func authenticate(reason: String) async -> Bool
}

struct DeviceBiometricsService: BiometricsService {
    var available: BiometryKind? {
        let context = LAContext()
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil) else { return nil }
        return switch context.biometryType {
        case .faceID: .faceID
        case .touchID: .touchID
        case .opticID: .opticID
        default: nil
        }
    }

    /// Asks for Face ID or Touch ID, without offering the phone's passcode instead.
    ///
    /// - Parameter reason: Why, as shown to the person.
    /// - Returns: Whether it succeeded.
    func authenticate(reason: String) async -> Bool {
        let context = LAContext()
        context.localizedFallbackTitle = ""
        return (try? await context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason)) ?? false
    }
}
