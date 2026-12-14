import SwiftUI

/// Home's top bar. The system draws the two actions in one Liquid Glass pill.
struct TopBarActions: ToolbarContent {
    let initials: String
    /// Shows the coral dot.
    var hasUnread = false
    let onNotifications: () -> Void
    let onSettings: () -> Void

    var body: some ToolbarContent {
        ToolbarItem(placement: .navigation) {
            Wordmark()
                .fixedSize()
                .padding(.leading, 8)
        }
        // The name is not a button, so it gets no glass.
        .sharedBackgroundVisibility(.hidden)

        ToolbarItemGroup(placement: .primaryAction) {
            Button(action: onNotifications) {
                Circle()
                    .strokeBorder(.textPrimary, lineWidth: 2)
                    .frame(width: 22, height: 22)
                    .overlay(alignment: .topTrailing) {
                        if hasUnread {
                            Circle().fill(.coral).frame(width: 8, height: 8).offset(x: 3, y: -3)
                        }
                    }
            }
            .accessibilityLabel("Notifications")

            Button(action: onSettings) {
                Avatar(initials: initials, size: 30, font: .inter(12, semibold: true))
            }
            .accessibilityLabel("Settings")
        }
    }
}

/// The initials in a circle, or a person while they aren't known yet.
struct Avatar: View {
    let initials: String
    let size: CGFloat
    let font: Font

    var body: some View {
        Group {
            if initials.isEmpty {
                Image(systemName: "person.fill")
            } else {
                Text(initials)
            }
        }
        .font(font)
        .foregroundStyle(.midnightBlack)
        .frame(width: size, height: size)
        .background(.lavender, in: .circle)
        .accessibilityHidden(true)
    }
}

#Preview("Top bar", traits: .vuelo) {
    NavigationStack {
        Color.screenBackground
            .ignoresSafeArea()
            .toolbar { TopBarActions(initials: "ST", hasUnread: true, onNotifications: {}, onSettings: {}) }
    }
}
