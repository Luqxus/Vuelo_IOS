import SwiftUI

struct LanguageView: View {
    let settings: LanguageSettings

    var body: some View {
        SettingsScreen(title: "Language") {
            SettingsSection(title: nil) {
                row(nil, title: Text("System default"), subtitle: "Follows your iPhone")
                ForEach(AppLanguage.allCases) { language in
                    row(language, title: Text(verbatim: language.name))
                }
            }
        }
    }

    /// One language to choose, with a tick if it is the current one.
    ///
    /// - Parameters:
    ///   - language: The language, or nil to follow the phone.
    ///   - title: Its name.
    ///   - subtitle: A smaller line under the name, if any.
    /// - Returns: The row.
    private func row(_ language: AppLanguage?, title: Text, subtitle: LocalizedStringKey? = nil) -> some View {
        let selected = settings.chosen == language
        return Button { settings.choose(language) } label: {
            SettingsRow(title: title, subtitle: subtitle.map { Text($0) }) {
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.alertText)
                        .accessibilityHidden(true)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

#Preview("Language", traits: .vuelo) {
    NavigationStack {
        LanguageView(settings: LanguageSettings(defaults: UserDefaults(suiteName: "vuelo.preview")!,
                                                domain: "vuelo.preview"))
    }
}
