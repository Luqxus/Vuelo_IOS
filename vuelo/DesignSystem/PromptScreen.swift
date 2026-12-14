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
    /// On a pushed screen the wordmark sits in the navigation bar, beside the back button.
    var isPushed = false
    @ViewBuilder let icon: Icon

    var body: some View {
        VStack(spacing: 0) {
            if !isPushed { Wordmark().wordmarkHeader() }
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
                        .foregroundStyle(.textPrimary)
                    Text(message)
                        .font(.inter(15, relativeTo: .subheadline))
                        .foregroundStyle(.textSecondary)
                        .padding(.top, 20)
                    if let note {
                        Text(note)
                            .font(.inter(12, relativeTo: .caption))
                            .foregroundStyle(.textSecondary)
                            .padding(.top, 20)
                    }
                    Button(primaryTitle, action: primaryAction)
                        .buttonStyle(.primaryAction)
                        .disabled(isWorking)
                        .padding(.top, 56)
                    Button(secondaryTitle, action: secondaryAction)
                        .buttonStyle(.plain)
                        .font(.inter(15, semibold: true))
                        .foregroundStyle(.textSecondary)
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
        .background(.screenBackground)
        .wordmarkBesideBack(isPushed)
    }
}
