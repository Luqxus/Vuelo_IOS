import Foundation

/// A pass as a row of the `Tickets` table. `scripts/create-tickets-table.py` makes the same columns.
nonisolated struct PassRow: Codable {
    var airline, flightNumber, fromCode, fromCity, fromAirport, toCode, toCity, toAirport: String
    var passenger, seat, seatClass, bookingReference, barcode: String
    var gate, terminal: String?
    var departure, arrival: String
    var boarding: String?
    var refundable: Bool

    private static let dates = Date.ISO8601FormatStyle(includingFractionalSeconds: true)

    /// The row's columns. Text is cut to the column's size, or the server would refuse it for ever.
    ///
    /// - Parameter pass: The pass.
    /// - Returns: The values, by column.
    static func data(for pass: Pass) -> [String: Any] {
        /// Cuts text to a column's size.
        ///
        /// - Parameters:
        ///   - value: The text.
        ///   - size: The most characters the column holds.
        /// - Returns: The text, cut if it is too long.
        func text(_ value: String, _ size: Int) -> String { String(value.prefix(size)) }

        /// Prepares a value that may be missing for the server.
        ///
        /// - Parameter value: The value, or nil.
        /// - Returns: The value, or a null that clears the column.
        func optional(_ value: String?) -> Any { value.map { $0 as Any } ?? NSNull() }
        return [
            "airline": text(pass.airline, 100), "flightNumber": text(pass.flightNumber, 16),
            "fromCode": text(pass.fromCode, 8), "fromCity": text(pass.fromCity, 100),
            "fromAirport": text(pass.fromAirport, 150),
            "toCode": text(pass.toCode, 8), "toCity": text(pass.toCity, 100), "toAirport": text(pass.toAirport, 150),
            "passenger": text(pass.passenger, 100), "seat": text(pass.seat, 8),
            "seatClass": text(pass.seatClass, 32), "bookingReference": text(pass.bookingReference, 16),
            "barcode": text(pass.barcode, 2000),
            "gate": optional(pass.gate.map { text($0, 8) }), "terminal": optional(pass.terminal.map { text($0, 8) }),
            "departure": pass.departure.formatted(dates), "arrival": pass.arrival.formatted(dates),
            "boarding": optional(pass.boarding?.formatted(dates)),
            "refundable": pass.refundable,
        ]
    }

    /// Turns the row back into a pass.
    ///
    /// - Parameter id: The row's ID.
    /// - Returns: The pass, or nil if the row's ID or dates can't be read.
    func pass(id: String) -> Pass? {
        guard let id = UUID(uuidString: id), let departure = try? Self.dates.parse(departure),
              let arrival = try? Self.dates.parse(arrival) else { return nil }
        return Pass(
            id: id, airline: airline, flightNumber: flightNumber, fromCode: fromCode, fromCity: fromCity,
            toCode: toCode, toCity: toCity, departure: departure, arrival: arrival,
            boarding: boarding.flatMap { try? Self.dates.parse($0) }, passenger: passenger, seat: seat,
            gate: gate, terminal: terminal, fromAirport: fromAirport, toAirport: toAirport,
            seatClass: seatClass, bookingReference: bookingReference, refundable: refundable, barcode: barcode
        )
    }
}
