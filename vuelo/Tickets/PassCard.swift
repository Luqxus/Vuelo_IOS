import SwiftUI

/// One card of the stack. Closed it is a row of the departure board; open it shows the pass.
struct PassCard: View {
    let pass: Pass
    let day: String
    let marker: Color
    var isExpired = false
    let isOpen: Bool
    let onTap: () -> Void
    let onDetails: () -> Void

    var body: some View {
        Button(action: onTap) { card }
            .buttonStyle(.plain)
            .accessibilityIdentifier("pass-\(pass.flightNumber)")
            // A button inside a button can't be tapped, so this one sits on top, where the card left room.
            .overlayPreferenceValue(DetailsSlot.self) { slot in
                if isOpen, let slot {
                    GeometryReader { proxy in
                        let frame = proxy[slot]
                        Button("More details", action: onDetails)
                            .buttonStyle(.plain)
                            .font(.inter(12, semibold: true))
                            .foregroundStyle(.coral)
                            .padding(.horizontal, 24)
                            .frame(height: frame.height)
                            .contentShape(.capsule)
                            .glassEffect(.regular.interactive(), in: .capsule)
                            // On the white panel the glass is light, whatever the app's dark look.
                            .environment(\.colorScheme, .light)
                            .position(x: frame.midX, y: frame.midY)
                    }
                    .transition(.opacity)
                }
            }
    }

    private var card: some View {
        let shape = RoundedRectangle(cornerRadius: isOpen ? 20 : 14)
        return VStack(spacing: 0) {
            row
            if isOpen {
                details
                    .opacity(dimming)
                    .transition(.opacity)
            }
        }
        .frame(height: isOpen ? StackLayout.openHeight : StackLayout.closedHeight, alignment: .top)
        .frame(maxWidth: .infinity)
        .background(.charcoal)
        .clipShape(shape)
        // Clear glass over the card's colour edges it, in place of a border.
        .glassEffect(.clear, in: shape)
        .shadow(color: .black.opacity(0.35), radius: 5, y: -4)
        .contentShape(shape)
    }

    /// Fades an expired pass. The card's background stays solid, as cards lie over one another.
    private var dimming: Double { isExpired ? 0.45 : 1 }

    private var row: some View {
        HStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 2)
                .fill(marker)
                .frame(width: 4, height: 18)
                .padding(.trailing, 10)
                .opacity(dimming)
            Text(PassFormat.time(pass.departure))
                .font(.mono(14))
                .foregroundStyle(.sunshine)
                .frame(width: 68, alignment: .leading)
                .opacity(dimming)
            Text("\(pass.fromCode) → \(pass.toCode)")
                .font(.mono(14))
                .foregroundStyle(.pureWhite)
                .opacity(dimming)
            Spacer()
            if isExpired {
                Text("EXPIRED")
                    .font(.monoRegular(11))
                    .foregroundStyle(.coral)
                    .padding(.trailing, 8)
            }
            Text(day)
                .font(.monoRegular(11))
                .foregroundStyle(.silverMist)
        }
        .padding(.leading, 14)
        .padding(.trailing, 16)
        .frame(height: 60)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                flaps(pass.fromCode)
                Spacer()
                Image(.icPlane)
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: 24, height: 24)
                    .foregroundStyle(.sunshine)
                    .accessibilityHidden(true)
                Spacer()
                flaps(pass.toCode)
            }
            .padding(.top, -6)

            HStack {
                Text(pass.fromCity)
                Spacer()
                Text(pass.toCity)
            }
            .font(.inter(12))
            .foregroundStyle(.silverMist)
            .lineLimit(1)
            .padding(.top, 8)

            HStack(alignment: .top, spacing: 0) {
                fact("FLIGHT", pass.flightNumber).frame(width: 102, alignment: .leading)
                fact("BOARDS", pass.boarding.map(PassFormat.time) ?? "–").frame(width: 102, alignment: .leading)
                fact("GATE", pass.gate ?? "–").frame(maxWidth: .infinity, alignment: .leading)
                fact("SEAT", pass.seat)
            }
            .padding(.top, 12)

            barcode
                .padding(.horizontal, -8)
                .padding(.top, 16)
        }
        .padding(.horizontal, 20)
    }

    private func flaps(_ code: String) -> some View {
        HStack(spacing: 3) {
            ForEach(Array(code.enumerated()), id: \.offset) { _, character in
                SplitFlap(character: character, tone: .ink, width: 40, height: 58, fontSize: 30)
                    .frame(width: 40)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(code)
    }

    private func fact(_ label: LocalizedStringKey, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(label)
                .font(.monoRegular(10))
                .tracking(0.8)
                .foregroundStyle(.silverMist)
            Text(value)
                .font(.mono(18))
                .foregroundStyle(.pureWhite)
        }
        .lineLimit(1)
        .accessibilityElement(children: .combine)
    }

    private var barcode: some View {
        VStack(spacing: 0) {
            PassBarcodeImage(message: pass.barcode)
                .frame(maxWidth: .infinity)
                .frame(height: 78)
                .padding(.horizontal, 16)
                .padding(.top, 28)
            Spacer(minLength: 0)
            if pass.barcode.isEmpty {
                Text("No barcode on this pass")
                    .font(.inter(12, semibold: true))
                    .foregroundStyle(.steelGray)
            }
            Color.clear
                .frame(height: 44)
                .anchorPreference(key: DetailsSlot.self, value: .bounds) { $0 }
                .padding(.bottom, 12)
        }
        .frame(height: 184)
        .background(.pureWhite, in: .rect(cornerRadius: 12))
    }
}

/// Where the card leaves room for "More details".
private struct DetailsSlot: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil

    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = value ?? nextValue()
    }
}

#if DEBUG
#Preview("Open and closed", traits: .vuelo) {
    let pass = Pass.samples()[0]
    VStack {
        PassCard(pass: pass, day: "TODAY", marker: .sunshine, isOpen: true, onTap: {}, onDetails: {})
        PassCard(pass: pass, day: "22 DEC", marker: .skyBlue, isOpen: false, onTap: {}, onDetails: {})
        PassCard(pass: pass, day: "13 DEC", marker: .lavender, isExpired: true, isOpen: false, onTap: {}, onDetails: {})
    }
    .padding(16)
}
#endif
