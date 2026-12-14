import SwiftUI

/// The layout shared by choosing a PIN and unlocking with it.
struct PINScreen<PanelContent: View>: View {
    let title: LocalizedStringResource
    let subtitle: LocalizedStringResource
    let filled: Int
    let length: Int
    let message: LocalizedStringResource?
    /// Off on a pushed screen, where the navigation bar takes the top.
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
                    .foregroundStyle(.pureWhite)
                LocalizedText(subtitle)
                    .font(.inter(14, relativeTo: .subheadline))
                    .foregroundStyle(.silverMist)
                    .monospacedDigit()
                    .padding(.top, 4)
                PINDots(filled: filled, length: length)
                    .padding(.top, compact ? 20 : 36)
                pill
                    .frame(height: 30)
                    .padding(.vertical, 12)
                Spacer(minLength: 0)
                BottomPanel {
                    VStack(spacing: 0) {
                        panel(compact ? 60 : 72)
                    }
                    .padding(.top, compact ? 20 : 32)
                    .padding(.bottom, 12)
                }
            }
        }
        .background(.midnightBlack)
        .onChange(of: message) { _, message in
            if let message { AccessibilityNotification.Announcement(message.string(in: locale)).post() }
        }
    }

    @ViewBuilder private var header: some View {
        if showsBrand {
            Text("Vuelo")
                .font(.mono(20, relativeTo: .title3))
                .foregroundStyle(.pureWhite)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 30)
                .padding(.bottom, 44)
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
        }
    }
}

struct PINDots: View {
    let filled: Int
    let length: Int

    var body: some View {
        HStack(spacing: 16) {
            ForEach(0..<length, id: \.self) { index in
                Circle()
                    .fill(index < filled ? Color.sunshine : .slateBlueGray)
                    .frame(width: 16, height: 16)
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
    /// The keys sit on the charcoal panel, or on the black screen.
    var keyColor: Color = .midnightBlack
    let onDigit: (Int) -> Void
    let onDelete: () -> Void

    var body: some View {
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
                        .buttonStyle(KeyStyle(size: keySize, color: keyColor))
                } else {
                    Color.clear.frame(width: keySize, height: keySize)
                }
                digit(0)
                Button("Delete", systemImage: "delete.left", action: onDelete)
                    .labelStyle(.iconOnly)
                    .buttonStyle(KeyStyle(size: keySize, color: keyColor))
            }
        }
    }

    private func digit(_ value: Int) -> some View {
        Button("\(value)") { onDigit(value) }
            .buttonStyle(KeyStyle(size: keySize, color: keyColor))
    }

    private struct KeyStyle: ButtonStyle {
        let size: CGFloat
        let color: Color

        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .font(.custom("SpaceMono-Bold", fixedSize: 22))
                .foregroundStyle(.pureWhite)
                .frame(width: size, height: size)
                .background(configuration.isPressed ? Color.slateBlueGray : color, in: .circle)
                .contentShape(.circle)
        }
    }
}
