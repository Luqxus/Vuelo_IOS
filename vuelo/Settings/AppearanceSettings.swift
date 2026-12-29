import Foundation
import Observation
#if os(iOS)
import UIKit
#endif

nonisolated enum AppAppearance: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: Self { self }

    var name: LocalizedStringResource {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }
}

/// Whether the app is light, dark, or does as the iPhone does.
@Observable
final class AppearanceSettings {
    private static let key = "appearance"

    private(set) var chosen: AppAppearance

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        chosen = defaults.string(forKey: Self.key).flatMap(AppAppearance.init) ?? .system
    }

    /// Changes the app's appearance and remembers it.
    ///
    /// - Parameter appearance: Light, dark, or the same as the phone.
    func choose(_ appearance: AppAppearance) {
        chosen = appearance
        defaults.set(appearance.rawValue, forKey: Self.key)
    }

    /// Set on the windows, so that sheets already open change too.
    ///
    /// - Parameter appearance: Light, dark, or the same as the phone.
    static func apply(_ appearance: AppAppearance) {
        #if os(iOS)
        let style: UIUserInterfaceStyle = switch appearance {
        case .system: .unspecified
        case .light: .light
        case .dark: .dark
        }
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            for window in scene.windows { window.overrideUserInterfaceStyle = style }
        }
        #endif
    }
}
