import SwiftUI

/// The glass capsule at the top of Home: notifications and the person's initials.
struct TopBarActions: View {
    let initials: String
    /// Shows the coral dot.
    var hasUnread = false
    let onNotifications: () -> Void
    let onSettings: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            Button(action: onNotifications) {
                Circle()
                    .strokeBorder(.pureWhite, lineWidth: 2)
                    .frame(width: 22, height: 22)
                    .overlay(alignment: .topTrailing) {
                        if hasUnread {
                            Circle().fill(.coral).frame(width: 8, height: 8).offset(x: 3, y: -3)
                        }
                    }
                    .frame(width: 46, height: 44)
                    .contentShape(.rect)
            }
            .accessibilityLabel("Notifications")

            Button(action: onSettings) {
                Avatar(initials: initials, size: 34, font: .inter(12, semibold: true))
                    .frame(width: 42, height: 44)
                    .contentShape(.rect)
            }
            .accessibilityLabel("Settings")
        }
        .buttonStyle(.plain)
        .padding(.leading, 2)
        .padding(.trailing, 2)
        .glassEffect(.regular.tint(.charcoal.opacity(0.48)).interactive(), in: .capsule)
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
    VStack(spacing: 20) {
        TopBarActions(initials: "ST", onNotifications: {}, onSettings: {})
        TopBarActions(initials: "", hasUnread: true, onNotifications: {}, onSettings: {})
    }
    .padding()
    .background(.midnightBlack)
}
