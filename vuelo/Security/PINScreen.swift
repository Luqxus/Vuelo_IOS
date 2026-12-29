import SwiftUI

/// The layout shared by choosing a PIN and unlocking with it.
struct PINScreen<PanelContent: View>: View {
    let title: LocalizedStringResource
    let subtitle: LocalizedStringResource
    let filled: Int
    let length: Int
    let message: LocalizedStringResource?
    /// Off on a pushed screen, where the wordmark sits in the navigation bar instead.
    var showsBrand = true
    /// The keypad and whatever sits under it. Receives the key size that fits the screen.
    @ViewBuilder let panel: (CGFloat) -> PanelContent

    @Environment(\.locale) private var locale

    var body: some View {
        GeometryReader { proxy in
            let compact = proxy.size.height < 700
            VStack(spacing: 0) {
                header
                Spacer(minLength: 8)
                LocalizedText(title)
                    .font(.mono(24, relativeTo: .title2))
                    .foregroundStyle(.textPrimary)
                LocalizedText(subtitle)
                    .font(.inter(14, relativeTo: .subheadline))
                    .foregroundStyle(.textSecondary)
                    .monospacedDigit()
                    .padding(.top, 4)
                PINDots(filled: filled, length: length)
                    .padding(.top, compact ? 20 : 36)
                pill
                    .frame(height: 30)
                    .padding(.vertical, 12)
                Spacer(minLength: 0)
                VStack(spacing: 0) {
                    panel(compact ? 60 : 72)
                }
                .padding(.top, compact ? 20 : 32)
                .padding(.bottom, 12)
            }
            // Without the wordmark's row nothing else is full width, and the column would sit at the left.
            .frame(maxWidth: .infinity)
        }
        .background(.screenBackground)
        .wordmarkBesideBack(!showsBrand)
        .onChange(of: message) { _, message in
            if let message { AccessibilityNotification.Announcement(message.string(in: locale)).post() }
        }
    }

    @ViewBuilder private var header: some View {
        if showsBrand {
            Wordmark()
                .wordmarkHeader()
                .padding(.bottom, 44)
        } else {
            // The wordmark's row is taller than the navigation bar that replaces it here.
            // Keeping the difference puts the title and dots where they are on the screen before.
            Color.clear.frame(height: 50)
        }
    }

    @ViewBuilder private var pill: some View {
        if let message {
            LocalizedText(message)
                .font(.inter(12, semibold: true, relativeTo: .caption))
                .foregroundStyle(.midnightBlack)
                .padding(.horizontal, 24)
                .frame(minHeight: 30)
                .background(.coral, in: .capsule)
                .glassEffect(.clear, in: .capsule)
        }
    }
}

struct PINDots: View {
    let filled: Int
    let length: Int

    var body: some View {
        // No blending between neighbours: each dot stays its own drop of glass.
        GlassEffectContainer(spacing: 0) {
            HStack(spacing: 16) {
                ForEach(0..<length, id: \.self) { index in
                    Circle()
                        .fill(index < filled ? Color.accentText : .hairline)
                        .frame(width: 16, height: 16)
                        .glassEffect(.clear, in: .circle)
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("\(filled) of \(length) digits entered")
    }
}

struct Keypad: View {
    /// The optional key left of zero.
    struct Accessory {
        let title: LocalizedStringKey
        let symbol: String
        let action: () -> Void
    }

    var keySize: CGFloat = 72
    var accessory: Accessory?
    let onDigit: (Int) -> Void
    let onDelete: () -> Void

    var body: some View {
        GlassEffectContainer(spacing: 0) {
            Grid(horizontalSpacing: 30, verticalSpacing: 14) {
                ForEach([[1, 2, 3], [4, 5, 6], [7, 8, 9]], id: \.self) { row in
                    GridRow {
                        ForEach(row, id: \.self, content: digit)
                    }
                }
                GridRow {
                    if let accessory {
                        Button(accessory.title, systemImage: accessory.symbol, action: accessory.action)
                            .labelStyle(.iconOnly)
                            .buttonStyle(KeyStyle(size: keySize))
                    } else {
                        Color.clear.frame(width: keySize, height: keySize)
                    }
                    digit(0)
                    Button("Delete", systemImage: "delete.left", action: onDelete)
                        .labelStyle(.iconOnly)
                        .buttonStyle(KeyStyle(size: keySize))
                }
            }
        }
    }

    /// One number key of the keypad.
    ///
    /// - Parameter value: The number, from 0 to 9.
    /// - Returns: The key.
    private func digit(_ value: Int) -> some View {
        Button("\(value)") { onDigit(value) }
            .buttonStyle(KeyStyle(size: keySize))
    }

    private struct KeyStyle: ButtonStyle {
        let size: CGFloat

        /// Draws a round key, which changes colour while it is pressed.
        ///
        /// - Parameter configuration: The key's label and whether it is pressed.
        /// - Returns: The key.
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .font(.custom("SpaceMono-Bold", fixedSize: 22))
                .foregroundStyle(.textPrimary)
                .frame(width: size, height: size)
                // Clear glass over a solid fill: tinted glass darkens the colour.
                .background(configuration.isPressed ? Color.hairline : .surface, in: .circle)
                .contentShape(.circle)
                .glassEffect(.clear.interactive(), in: .circle)
        }
    }
}
