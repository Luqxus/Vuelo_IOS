import SwiftData
import SwiftUI

/// Reports whatever biometry a preview asks for, and never succeeds.
private struct PreviewBiometricsService: BiometricsService {
    let available: BiometryKind?
    func authenticate(reason: String) async -> Bool { false }
}

extension AppServices {
    /// Services for previews, which leave the app's real saved state and PIN alone.
    static func preview(biometry: BiometryKind? = nil, lockedOut: Bool = false) -> AppServices {
        let defaults = UserDefaults(suiteName: "vuelo.preview")!
        defaults.removePersistentDomain(forName: "vuelo.preview")
        let biometrics = PreviewBiometricsService(available: biometry)
        let session = SessionService(
            defaults: defaults,
            pin: KeychainPINService(service: "vuelo.preview.pin"),
            biometrics: biometrics
        )
        if biometry != nil {
            session.finishBiometricsOffer(enabled: true)
        }
        if lockedOut {
            // No preview PIN is saved, so any attempt is a wrong one.
            for _ in 0..<SessionService.maximumAttempts {
                _ = session.submitPIN("000000")
            }
        }
        return AppServices(auth: PlaceholderAuthService(), biometrics: biometrics, session: session)
    }
}

/// Gives a preview the bundled fonts and the dark theme.
struct VueloPreview: PreviewModifier {
    static func makeSharedContext() async throws {
        AppFonts.register()
    }

    func body(content: Content, context: Void) -> some View {
        #if DEBUG
        content.preferredColorScheme(.dark).modelContainer(SampleData.container())
        #else
        content.preferredColorScheme(.dark).modelContainer(for: Ticket.self, inMemory: true)
        #endif
    }
}

extension PreviewTrait where T == Preview.ViewTraits {
    static var vuelo: PreviewTrait<T> { .modifier(VueloPreview()) }
}
