import SwiftUI

/// One card of the stack. Closed it is a row of the departure board; open it shows the pass.
struct PassCard: View {
    @Environment(\.colorScheme) private var colorScheme
    let pass: Pass
    let day: String
    let marker: Color
    var isExpired = false
    let isOpen: Bool
    let onTap: () -> Void
    let onDetails: () -> Void

    /// A closed card opens. An open one leads to its details, and its top row closes it.
    var body: some View {
        Button(action: isOpen ? onDetails : onTap) { card }
            .buttonStyle(.plain)
            .accessibilityIdentifier("pass-\(pass.flightNumber)")
            .accessibilityHint(isOpen ? Text("More details") : Text(verbatim: ""))
            // A button inside a button can't be tapped, so this one sits on top of the row.
            .overlay(alignment: .top) {
                if isOpen {
                    Button(action: onTap) { Color.clear.frame(height: 60).contentShape(.rect) }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Close pass")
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
        .background(.surface)
        .clipShape(shape)
        // Clear glass over the card's colour edges it, in place of a border.
        .glassEffect(.clear, in: shape)
        .shadow(color: .black.opacity(colorScheme == .dark ? 0.35 : 0.1), radius: 5, y: -4)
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
                .foregroundStyle(.accentText)
                .frame(width: 68, alignment: .leading)
                .opacity(dimming)
            Text("\(pass.fromCode) → \(pass.toCode)")
                .font(.mono(14))
                .foregroundStyle(.textPrimary)
                .opacity(dimming)
            Spacer()
            if isExpired {
                Text("EXPIRED")
                    .font(.monoRegular(11))
                    .foregroundStyle(.alertText)
                    .padding(.trailing, 8)
            }
            Text(day)
                .font(.monoRegular(11))
                .foregroundStyle(.textSecondary)
            if isOpen {
                Chevron()
                    .padding(.leading, 8)
            }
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
                    .foregroundStyle(.accentText)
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
            .foregroundStyle(.textSecondary)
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

    /// An airport code on split flaps, read out as a whole.
    ///
    /// - Parameter code: The airport's code.
    /// - Returns: One flap for each letter.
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

    /// A value under its label, such as the seat.
    ///
    /// - Parameters:
    ///   - label: What the value is.
    ///   - value: The value.
    /// - Returns: The value and its label.
    private func fact(_ label: LocalizedStringKey, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(label)
                .font(.monoRegular(10))
                .tracking(0.8)
                .foregroundStyle(.textSecondary)
            Text(value)
                .font(.mono(18))
                .foregroundStyle(.textPrimary)
        }
        .lineLimit(1)
        .accessibilityElement(children: .combine)
    }

    private var barcode: some View {
        VStack(spacing: 0) {
            PassBarcodeImage(message: pass.barcode)
                .frame(maxWidth: .infinity)
                .frame(height: 112)
                .padding(.horizontal, 16)
            if pass.barcode.isEmpty {
                Text("No barcode on this pass")
                    .font(.inter(12, semibold: true))
                    .foregroundStyle(.steelGray)
            }
        }
        .frame(height: 184)
        .background(.pureWhite, in: .rect(cornerRadius: 12))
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
