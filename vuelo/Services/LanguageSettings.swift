import Foundation
import Observation

/// The languages the app is written in. English is the source; the rest are in `Localizable.xcstrings`.
nonisolated enum AppLanguage: String, CaseIterable, Identifiable {
    case english = "en", spanish = "es", french = "fr", portuguese = "pt-BR"

    var id: Self { self }

    /// Each language's name for itself, so it can be found whatever is showing.
    var name: String {
        switch self {
        case .english: "English"
        case .spanish: "Español"
        case .french: "Français"
        case .portuguese: "Português"
        }
    }

    /// The first of `identifiers` that the app speaks, such as "es" for "es-MX".
    ///
    /// - Parameter identifiers: Languages, in the order the person prefers them.
    /// - Returns: The language, or nil if the app speaks none of them.
    static func matching(_ identifiers: [String]) -> AppLanguage? {
        for identifier in identifiers {
            let code = identifier.prefix { $0 != "-" && $0 != "_" }
            if let language = allCases.first(where: { $0.rawValue.hasPrefix(code) }) { return language }
        }
        return nil
    }
}

/// The language the app shows. The choice is stored where the iPhone's own per-app language
/// setting is, so the two agree, and system sheets follow it from the next launch.
@Observable
final class LanguageSettings {
    private static let key = "AppleLanguages"

    /// Nil follows the iPhone.
    private(set) var chosen: AppLanguage?
    /// Give this to the environment; text is looked up in its language.
    private(set) var locale: Locale

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let domain: String

    init(defaults: UserDefaults = .standard, domain: String = Bundle.main.bundleIdentifier ?? "vuelo") {
        self.defaults = defaults
        self.domain = domain
        let own = defaults.persistentDomain(forName: domain)?[Self.key] as? [String]
        let saved = own.flatMap(AppLanguage.matching)
        chosen = saved
        locale = saved.map(Self.locale) ?? .autoupdatingCurrent
    }

    /// Changes the app's language and remembers it.
    ///
    /// - Parameter language: The language, or nil to follow the phone.
    func choose(_ language: AppLanguage?) {
        chosen = language
        if let language {
            defaults.set([language.rawValue], forKey: Self.key)
        } else {
            defaults.removeObject(forKey: Self.key)
        }
        // With no choice of its own, this reads the iPhone's list.
        let spoken = language ?? AppLanguage.matching(defaults.stringArray(forKey: Self.key) ?? []) ?? .english
        locale = Self.locale(for: spoken)
    }

    /// The language with the phone's own region, so dates and numbers stay familiar.
    ///
    /// - Parameter language: The language.
    /// - Returns: The locale.
    nonisolated static func locale(for language: AppLanguage) -> Locale {
        var components = Locale.Components(locale: .current)
        components.languageComponents = Locale.Language.Components(identifier: language.rawValue)
        if components.region == nil { components.region = Locale.current.region }
        return Locale(components: components)
    }
}
