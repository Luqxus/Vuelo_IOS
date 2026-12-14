import Foundation
import Testing
@testable import vuelo

struct AppLanguageTests {
    @Test(arguments: [("es-MX", AppLanguage.spanish), ("fr_CA", .french), ("pt-PT", .portuguese), ("en-ZA", .english)])
    func aRegionalVariantMatchesItsLanguage(identifier: String, language: AppLanguage) {
        #expect(AppLanguage.matching([identifier]) == language)
    }

    @Test func theFirstLanguageTheAppSpeaksWins() {
        #expect(AppLanguage.matching(["de-DE", "fr-FR", "es"]) == .french)
        #expect(AppLanguage.matching(["de-DE"]) == nil)
    }
}

struct LanguageSettingsTests {
    private let domain = "vuelo.tests.language.\(UUID().uuidString)"

    private func settings() -> LanguageSettings {
        LanguageSettings(defaults: UserDefaults(suiteName: domain)!, domain: domain)
    }

    @Test func aChoiceIsKeptForTheNextLaunch() {
        defer { UserDefaults.standard.removePersistentDomain(forName: domain) }
        let first = settings()
        #expect(first.chosen == nil)
        first.choose(.french)
        #expect(first.locale.language.languageCode?.identifier == "fr")

        let next = settings()
        #expect(next.chosen == .french && next.locale.language.languageCode?.identifier == "fr")

        next.choose(nil)
        #expect(settings().chosen == nil)
    }
}

struct TranslationTests {
    private func locale(_ language: AppLanguage) -> Locale { LanguageSettings.locale(for: language) }

    @Test(arguments: [(AppLanguage.english, "Sign in"), (.spanish, "Iniciar sesión"),
                      (.french, "Se connecter"), (.portuguese, "Entrar")])
    func textFollowsTheChosenLanguage(language: AppLanguage, expected: String) {
        #expect(LocalizedStringResource("Sign in").string(in: locale(language)) == expected)
    }

    @Test(arguments: [(1, "1 pase"), (2, "2 pases")])
    func countedPhrasesAgreeWithTheNumber(count: Int, expected: String) {
        let resource: LocalizedStringResource = "\(count) passes"
        #expect(resource.string(in: locale(.spanish)) == expected)
    }

    @Test func theDayOnAPassIsTranslated() {
        let gmt = TimeZone(identifier: "GMT")!
        let day = Date(timeIntervalSince1970: 1_797_000_000)
        #expect(PassFormat.day(day, today: day, timeZone: gmt, locale: locale(.spanish)) == "HOY")
    }

    /// A phrase added in English only would otherwise go unnoticed.
    @Test func everyPhraseIsInEveryLanguageWithItsBlanks() throws {
        let file = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appending(path: "vuelo/Localizable.xcstrings")
        let catalog = try JSONSerialization.jsonObject(with: Data(contentsOf: file)) as? [String: Any]
        let strings = try #require(catalog?["strings"] as? [String: [String: Any]])

        for (key, entry) in strings where entry["shouldTranslate"] as? Bool != false {
            for language in AppLanguage.allCases where language != .english {
                let localizations = entry["localizations"] as? [String: Any]
                let text = localizations?[language.rawValue]
                let values = text.map(values) ?? []
                #expect(!values.isEmpty, "\(key) has no \(language.name)")
                for value in values {
                    #expect(blanks(value) == blanks(key), "\(key): \(value)")
                }
            }
        }
    }

    /// Every translated string under an entry, plural forms included.
    private func values(_ node: Any) -> [String] {
        guard let node = node as? [String: Any] else { return [] }
        if let value = node["value"] as? String { return [value] }
        return node.values.flatMap(values)
    }

    /// The format specifiers, without their positions.
    private func blanks(_ text: String) -> [String] {
        text.matches(of: /%(?:\d\$)?(lld|@)/).map { String($0.output.1) }.sorted()
    }
}
