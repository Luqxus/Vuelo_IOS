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
            .foregroundStyle(.screenBackground)
        }
        .frame(height: 24)
        .accessibilityHidden(true)
    }

    private struct Line: Shape {
        /// Draws a level line across the middle.
        ///
        /// - Parameter rect: The space to draw in.
        /// - Returns: The line.
        func path(in rect: CGRect) -> Path {
            Path { $0.move(to: CGPoint(x: rect.minX, y: rect.midY)); $0.addLine(to: CGPoint(x: rect.maxX, y: rect.midY)) }
        }
    }
}

/// Both airports, large, with the plane between them.
struct TicketRoute: View {
    let pass: Pass

    var body: some View {
        HStack(alignment: .top) {
            end(pass.fromCode, pass.fromCity, .leading)
            Spacer()
            Image(.icPlane).renderingMode(.template).foregroundStyle(.midnightBlack).padding(.top, 14)
            Spacer()
            end(pass.toCode, pass.toCity, .trailing)
        }
        .padding(20)
    }

    /// One end of the route: an airport's code over its city.
    ///
    /// - Parameters:
    ///   - code: The airport's code.
    ///   - city: Its city.
    ///   - alignment: The side of the ticket it is on.
    /// - Returns: The code and city.
    private func end(_ code: String, _ city: String, _ alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 0) {
            Text(code).font(.mono(40)).foregroundStyle(.midnightBlack)
            Text(city).font(.inter(11)).foregroundStyle(.steelGray)
        }
    }
}

/// A small label over a large value, on the white part of a ticket.
struct TicketValue: View {
    let label: LocalizedStringKey
    let value: String
    var required = false

    init(_ label: LocalizedStringKey, _ value: String, required: Bool = false) {
        self.label = label
        self.value = value
        self.required = required
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.monoRegular(10)).foregroundStyle(required ? Color.coral : .steelGray)
            Text(value).font(.mono(22)).foregroundStyle(required ? Color.coral : .midnightBlack)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .accessibilityElement(children: .combine)
    }
}

extension SeatClass {
    /// Shortens a seat class to fit a ticket's column.
    ///
    /// - Parameter name: One of the names in `SeatClass`.
    /// - Returns: The short name.
    static func short(_ name: String) -> LocalizedStringResource {
        switch name {
        case business: "BUS"
        case first: "FIRST"
        case premiumEconomy: "PREM"
        default: "ECON"
        }
    }
}

/// The full-width buttons of the Add flight screens.
struct FlightButtonStyle: ButtonStyle {
    var outlined = false

    /// Draws a wide button, filled or only outlined, which fades while it is pressed.
    ///
    /// - Parameter configuration: The button's label and whether it is pressed.
    /// - Returns: The button.
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.mono(14))
            .foregroundStyle(outlined ? Color.accentText : .midnightBlack)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(outlined ? Color.clear : .sunshine, in: .rect(cornerRadius: 18))
            .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(.accentText, lineWidth: 1) }
            .contentShape(.rect)
            // Clear glass keeps the colours; an outlined button stays see-through.
            .glassEffect(.clear.interactive(), in: .rect(cornerRadius: 18))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}
