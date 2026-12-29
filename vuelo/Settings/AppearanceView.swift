import SwiftUI

struct AppearanceView: View {
    let settings: AppearanceSettings

    var body: some View {
        SettingsScreen(title: "Appearance") {
            SettingsSection(title: nil) {
                ForEach(AppAppearance.allCases) { appearance in
                    row(appearance)
                }
            }
        }
    }

    /// One appearance to choose, with a tick if it is the current one.
    ///
    /// - Parameter appearance: The appearance.
    /// - Returns: The row.
    private func row(_ appearance: AppAppearance) -> some View {
        let selected = settings.chosen == appearance
        return Button { settings.choose(appearance) } label: {
            SettingsRow(title: Text(appearance.name),
                        subtitle: appearance == .system ? Text("Follows your iPhone") : nil) {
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

#Preview("Appearance", traits: .vuelo) {
    NavigationStack {
        AppearanceView(settings: AppearanceSettings(defaults: UserDefaults(suiteName: "vuelo.preview")!))
    }
}
