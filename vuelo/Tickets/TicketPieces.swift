import SwiftUI

/// The sunshine band across the top of a ticket.
struct AirlineBand: View {
    let airline: String
    let flight: String

    var body: some View {
        HStack {
            Text(airline.uppercased()).lineLimit(1)
            Spacer()
            Text(flight)
        }
        .font(.mono(15))
        .foregroundStyle(.midnightBlack)
        .padding(.horizontal, 20)
        .frame(height: 50)
        .background(.sunshine)
    }
}

/// The perforation, with a notch bitten out of each side.
struct TearLine: View {
    var body: some View {
        ZStack {
            Line()
                .stroke(.silverMist, style: StrokeStyle(lineWidth: 1, dash: [11, 11]))
                .frame(height: 1)
                .padding(.horizontal, 20)
            HStack {
                Circle().frame(width: 24, height: 24).offset(x: -12)
                Spacer()
                Circle().frame(width: 24, height: 24).offset(x: 12)
            }
            .foregroundStyle(.midnightBlack)
        }
        .frame(height: 24)
        .accessibilityHidden(true)
    }

    private struct Line: Shape {
        func path(in rect: CGRect) -> Path {
            Path { $0.move(to: CGPoint(x: rect.minX, y: rect.midY)); $0.addLine(to: CGPoint(x: rect.maxX, y: rect.midY)) }
        }
    }
}

/// The full-width buttons of the Add flight screens.
struct FlightButtonStyle: ButtonStyle {
    var outlined = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.mono(14))
            .foregroundStyle(outlined ? Color.sunshine : .midnightBlack)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(outlined ? Color.clear : .sunshine, in: .rect(cornerRadius: 18))
            .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(.sunshine, lineWidth: 1) }
            .contentShape(.rect)
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}
