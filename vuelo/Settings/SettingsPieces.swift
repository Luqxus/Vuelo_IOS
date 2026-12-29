import SwiftUI

/// A titled group of rows on a charcoal card.
struct SettingsSection<Rows: View>: View {
    let title: LocalizedStringKey?
    var dot: Color = .sunshine
    @ViewBuilder let rows: Rows
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let title {
                HStack(spacing: 8) {
                    Circle().fill(dot).frame(width: 7, height: 7).accessibilityHidden(true)
                    Text(title)
                        .textCase(.uppercase)
                        .font(.monoRegular(10, relativeTo: .caption2))
                        .foregroundStyle(.textSecondary)
                        .accessibilityAddTraits(.isHeader)
                }
                .padding(.leading, 22)
            }
            VStack(spacing: 0) {
                Group(subviews: rows) { subviews in
                    ForEach(subviews) { row in
                        if row.id != subviews.first?.id {
                            Divider().padding(.horizontal, 18)
                        }
                        row
                    }
                }
            }
            .background(colorScheme == .light ? AnyShapeStyle(.surface) : AnyShapeStyle(.fill.tertiary),
                        in: .rect(cornerRadius: 22))
        }
    }
}

/// A title, an optional line under it and whatever sits on the right.
struct SettingsRow<Trailing: View>: View {
    let title: Text
    var subtitle: Text?
    @ViewBuilder var trailing: Trailing
    private var titleColor = Color.textPrimary

    init(title: Text, subtitle: Text? = nil, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing()
    }

    init(title: LocalizedStringKey, subtitle: LocalizedStringKey? = nil, @ViewBuilder trailing: () -> Trailing) {
        self.init(title: Text(title), subtitle: subtitle.map { Text($0) }, trailing: trailing)
    }

    /// Titled in the system's red, for a row that ends or removes something.
    ///
    /// - Returns: The row with a red title.
    func destructive() -> Self {
        var row = self
        row.titleColor = .red
        return row
    }

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                title
                    .font(.mono(14, relativeTo: .subheadline))
                    .foregroundStyle(titleColor)
                if let subtitle {
                    subtitle
                        .font(.inter(11, relativeTo: .caption2))
                        .foregroundStyle(.textSecondary)
                }
            }
            Spacer(minLength: 0)
            trailing
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(minHeight: 44)
        .contentShape(.rect)
    }
}

extension SettingsRow where Trailing == EmptyView {
    init(title: LocalizedStringKey, subtitle: LocalizedStringKey? = nil) {
        self.init(title: title, subtitle: subtitle) { EmptyView() }
    }
}

struct Chevron: View {
    var body: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.textSecondary)
            .accessibilityHidden(true)
    }
}

/// The switch as drawn in the design: a dark knob on yellow when on.
struct BoardToggleStyle: ToggleStyle {
    /// Draws the app's own switch, in its colours.
    ///
    /// - Parameter configuration: The switch's label and whether it is on.
    /// - Returns: The switch.
    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack {
                configuration.label
                Capsule()
                    .fill(configuration.isOn ? Color.sunshine : .hairline)
                    .frame(width: 51, height: 31)
                    .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                        Circle()
                            .fill(configuration.isOn ? Color.midnightBlack : .pureWhite)
                            .frame(width: 27, height: 27)
                            .padding(2)
                    }
                    .animation(.snappy(duration: 0.2), value: configuration.isOn)
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(configuration.isOn ? "1" : "0")
    }
}

/// The frame shared by the screens in the settings sheet.
struct SettingsScreen<Content: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                content
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(title)
                    .font(.mono(15, relativeTo: .headline))
                    .foregroundStyle(.textPrimary)
                    .accessibilityAddTraits(.isHeader)
            }
        }
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}
