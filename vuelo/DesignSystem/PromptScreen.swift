import SwiftUI

/// A yellow badge above a panel that asks one question with two answers.
struct PromptScreen<Icon: View>: View {
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    var note: LocalizedStringKey?
    let primaryTitle: LocalizedStringKey
    let primaryAction: () -> Void
    let secondaryTitle: LocalizedStringKey
    let secondaryAction: () -> Void
    var isWorking = false
    @ViewBuilder let icon: Icon

    var body: some View {
        VStack(spacing: 0) {
            Text("Vuelo")
                .font(.mono(20, relativeTo: .title3))
                .foregroundStyle(.pureWhite)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 30)
            Spacer(minLength: 16)
            icon
                .foregroundStyle(.midnightBlack)
                .frame(width: 160, height: 160)
                .background(.sunshine, in: .circle)
                .accessibilityHidden(true)
            Spacer(minLength: 16)
            BottomPanel {
                VStack(spacing: 0) {
                    Text(title)
                        .font(.mono(24, relativeTo: .title2))
                        .foregroundStyle(.pureWhite)
                    Text(message)
                        .font(.inter(15, relativeTo: .subheadline))
                        .foregroundStyle(.silverMist)
                        .padding(.top, 20)
                    if let note {
                        Text(note)
                            .font(.inter(12, relativeTo: .caption))
                            .foregroundStyle(.silverMist)
                            .padding(.top, 20)
                    }
                    Button(primaryTitle, action: primaryAction)
                        .buttonStyle(.primaryAction)
                        .disabled(isWorking)
                        .padding(.top, 56)
                    Button(secondaryTitle, action: secondaryAction)
                        .buttonStyle(.plain)
                        .font(.inter(15, semibold: true))
                        .foregroundStyle(.silverMist)
                        .frame(minHeight: 44)
                        .padding(.top, 10)
                }
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 24)
                .padding(.top, 36)
                .padding(.bottom, 12)
            }
        }
        .background(.midnightBlack)
    }
}
