import SwiftUI

/// A legal document. Its text has not been written yet, so bars stand where it will go.
struct LegalPage: View {
    let title: LocalizedStringKey
    let headings: [LocalizedStringKey]

    static let privacy = LegalPage(title: "Privacy policy",
                                   headings: ["What we collect", "How we use it", "Who we share it with", "Your choices"])
    static let terms = LegalPage(title: "Terms and conditions",
                                 headings: ["Using Vuelo", "Your account", "Flight information", "Changes to these terms"])

    var body: some View {
        SettingsScreen(title: title) {
            Text("Placeholder. Replace with your reviewed legal text.")
                .font(.inter(12, semibold: true, relativeTo: .caption))
                .foregroundStyle(.alertText)
            ForEach(headings.indices, id: \.self) { index in
                VStack(alignment: .leading, spacing: 10) {
                    Text(headings[index])
                        .font(.mono(13, relativeTo: .footnote))
                        .foregroundStyle(.textPrimary)
                        .padding(.bottom, 8)
                    ForEach(0..<5, id: \.self) { line in
                        Capsule()
                            .fill(.hairline)
                            .frame(height: 8)
                            .frame(maxWidth: line == 4 ? 210 : .infinity, alignment: .leading)
                            .accessibilityHidden(true)
                    }
                }
            }
        }
    }
}

#Preview("Privacy policy", traits: .vuelo) {
    NavigationStack { LegalPage.privacy }
}
