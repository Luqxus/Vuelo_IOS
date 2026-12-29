import SwiftUI

// MARK: - Buttons

struct ActionButtonStyle: ButtonStyle {
    var background: Color = .sunshine

    /// Draws a wide button, which fades while it is pressed.
    ///
    /// - Parameter configuration: The button's label and whether it is pressed.
    /// - Returns: The button.
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.inter(15, semibold: true))
            .foregroundStyle(.midnightBlack)
            .frame(maxWidth: .infinity, minHeight: 52)
            // Clear glass over a solid fill: tinted glass dulls the colour.
            .background(background, in: .rect(cornerRadius: 12))
            .contentShape(.rect(cornerRadius: 12))
            .glassEffect(.clear.interactive(), in: .rect(cornerRadius: 12))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

extension ButtonStyle where Self == ActionButtonStyle {
    static var primaryAction: ActionButtonStyle { ActionButtonStyle() }
}

/// Apple's Liquid Glass button across the width, tinted.
struct GlassActionButton<Content: View>: View {
    var tint: Color = .sunshine
    let action: () -> Void
    @ViewBuilder let label: Content

    var body: some View {
        Button(action: action) {
            label
                .foregroundStyle(.midnightBlack)
                // With the glass padding, 64 tall like the onboarding ">" button.
                .frame(maxWidth: .infinity, minHeight: 34)
        }
        .buttonStyle(.glass(.regular.tint(tint)))
        // The same corners as that button, not a capsule.
        .buttonBorderShape(.roundedRectangle(radius: 24))
        .controlSize(.large)
    }
}

extension GlassActionButton where Content == Text {
    init(_ title: LocalizedStringKey, action: @escaping () -> Void) {
        self.init(action: action) { Text(title).font(.inter(15, semibold: true)) }
    }
}

// MARK: - Input field

struct InputField: View {
    let label: LocalizedStringKey
    let prompt: Text
    @Binding var text: String
    var isSecure = false
    var error: LocalizedStringResource?

    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            VStack(alignment: .leading, spacing: 4) {
                Text(label)
                    .font(.inter(11, relativeTo: .caption2))
                    .foregroundStyle(.textSecondary)
                    .accessibilityHidden(true)
                Group {
                    if isSecure {
                        SecureField(label, text: $text, prompt: promptText)
                    } else {
                        TextField(label, text: $text, prompt: promptText)
                    }
                }
                .labelsHidden()
                .accessibilityLabel(label)
                .textFieldStyle(.plain)
                .font(.inter(16))
                .foregroundStyle(.textPrimary)
                .focused($focused)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(.surface, in: .rect(cornerRadius: 12))
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(error != nil ? Color.coral : focused ? Color.accentText : .clear, lineWidth: 1)
            }
            .contentShape(.rect)
            .onTapGesture { focused = true }

            if let error {
                LocalizedText(error)
                    .font(.inter(12, relativeTo: .caption))
                    .foregroundStyle(.alertText)
            }
        }
    }

    private var promptText: Text {
        prompt.foregroundStyle(.steelGray)
    }
}

// MARK: - Split flap

struct SplitFlap: View {
    enum Tone {
        case charcoal, sunshine, ink, coral, coralInk

        var tile: Color {
            switch self {
            case .charcoal: .charcoal
            case .sunshine: .sunshine
            case .ink: .midnightBlack
            case .coral, .coralInk: .coral
            }
        }

        var letter: Color { self == .sunshine || self == .coralInk ? .midnightBlack : .pureWhite }
        var hinge: Color {
            switch self {
            case .ink, .coral, .coralInk: .charcoal
            default: .midnightBlack
            }
        }
    }

    let character: Character
    var tone: Tone = .charcoal
    var width: CGFloat = 50
    var height: CGFloat = 70
    var fontSize: CGFloat = 40

    var body: some View {
        ZStack {
            Text(String(character))
                .font(.custom("SpaceMono-Bold", fixedSize: fontSize))
                .foregroundStyle(tone.letter)
            Rectangle()
                .fill(tone.hinge)
                .frame(height: 2)
        }
        .frame(maxWidth: width)
        .frame(height: height)
        .background(tone.tile, in: .rect(cornerRadius: height > 60 ? 7 : 8))
    }
}

struct SplitFlapWord: View {
    let resource: LocalizedStringResource
    var tone: SplitFlap.Tone = .charcoal
    @Environment(\.locale) private var locale

    init(word: LocalizedStringResource, tone: SplitFlap.Tone = .charcoal) {
        resource = word
        self.tone = tone
    }

    var body: some View {
        let word = resource.string(in: locale)
        HStack(spacing: 4) {
            ForEach(Array(word.enumerated()), id: \.offset) { _, character in
                SplitFlap(character: character, tone: tone)
                    .frame(maxWidth: 50)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(word)
    }
}

// MARK: - Small pieces

struct OrDivider: View {
    var body: some View {
        HStack(spacing: 19) {
            line
            Text("or").font(.inter(13, relativeTo: .footnote)).foregroundStyle(.textSecondary)
            line
        }
    }

    private var line: some View {
        Rectangle().fill(.hairline).frame(height: 1)
    }
}

/// The rounded charcoal panel that anchors the bottom of several screens.
struct BottomPanel<Content: View>: View {
    var cornerRadius: CGFloat = 44
    @ViewBuilder var content: Content

    var body: some View {
        content
            .frame(maxWidth: .infinity)
            .background {
                UnevenRoundedRectangle(topLeadingRadius: cornerRadius, topTrailingRadius: cornerRadius)
                    .fill(.surface)
                    .ignoresSafeArea(edges: .bottom)
            }
    }
}
