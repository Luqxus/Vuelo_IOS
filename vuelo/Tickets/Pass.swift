import Foundation

/// A boarding pass.
///
/// Flight times are the airport's own clock, as printed on a pass. They are kept as if they were GMT,
/// and shown in GMT, so they read the same wherever the phone is.
nonisolated struct Pass: Identifiable, Codable, Hashable {
    var id = UUID()
    var airline: String
    var flightNumber: String
    var fromCode: String
    var fromCity: String
    var toCode: String
    var toCity: String
    var departure: Date
    var arrival: Date
    var boarding: Date?
    var passenger: String
    var seat: String
    var gate: String?
    var terminal: String?
    var fromAirport = ""
    var toAirport = ""
    var seatClass = "Economy"
    var bookingReference = ""
    var refundable = false
    /// The text of the pass's barcode.
    var barcode = ""

    /// Over from the day after it lands. Flight times are each airport's own clock, so going by the
    /// minute could be hours out. `today` is read in the phone's time zone.
    ///
    /// - Parameters:
    ///   - today: The current time.
    ///   - timeZone: The phone's time zone.
    /// - Returns: Whether the flight is over.
    func isExpired(today: Date, timeZone: TimeZone = .current) -> Bool {
        var flight = Calendar(identifier: .gregorian)
        flight.timeZone = TimeZone(identifier: "GMT")!
        var local = flight
        local.timeZone = timeZone
        let landed = flight.dateComponents([.year, .month, .day], from: arrival)
        let now = local.dateComponents([.year, .month, .day], from: today)
        return (landed.year!, landed.month!, landed.day!) < (now.year!, now.month!, now.day!)
    }
}

nonisolated enum PassFormat {
    private static let gmt = TimeZone(identifier: "GMT")!

    /// Writes a time as on the ticket.
    ///
    /// - Parameter date: The time, on the airport's clock.
    /// - Returns: The time as HH:mm.
    static func time(_ date: Date) -> String {
        formatter("HH:mm").string(from: date)
    }

    /// "TODAY", or a date such as "22 DEC". `today` is read in the phone's time zone.
    ///
    /// - Parameters:
    ///   - date: The day, on the airport's clock.
    ///   - today: The current time.
    ///   - timeZone: The phone's time zone.
    ///   - locale: The language to use.
    /// - Returns: The day in capitals.
    static func day(_ date: Date, today: Date, timeZone: TimeZone = .current,
                    locale: Locale = Locale(identifier: "en_US_POSIX")) -> String {
        let day = formatter("d MMM")
        // English keeps the design's "22 DEC" whatever the region.
        if locale.language.languageCode?.identifier != "en" { day.locale = locale }
        let local = formatter("d MMM yyyy")
        local.timeZone = timeZone
        let flight = formatter("d MMM yyyy")
        guard flight.string(from: date) != local.string(from: today) else {
            return LocalizedStringResource("TODAY").string(in: locale)
        }
        return day.string(from: date).uppercased(with: locale)
    }

    /// Makes a formatter for times kept on the airport's clock.
    ///
    /// - Parameter format: The pattern, such as "HH:mm".
    /// - Returns: The formatter.
    private static func formatter(_ format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = gmt
        formatter.dateFormat = format
        return formatter
    }
}

#if DEBUG
extension Pass {
    /// Made-up passes, the ones in the designs, for previews and tests.
    ///
    /// - Parameter now: The time to count from.
    /// - Returns: The passes.
    nonisolated static func samples(from now: Date = .now) -> [Pass] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "GMT")!
        let today = calendar.startOfDay(for: now)

        /// Finds a time some days from today.
        ///
        /// - Parameters:
        ///   - days: How many days from today.
        ///   - hour: The hour.
        ///   - minute: The minute.
        /// - Returns: The time.
        func at(_ days: Int, _ hour: Int, _ minute: Int) -> Date {
            today.addingTimeInterval(TimeInterval(days * 86_400 + hour * 3_600 + minute * 60))
        }

        /// Makes a pass with a barcode the app can read back.
        ///
        /// - Parameters:
        ///   - number: The flight number.
        ///   - from: The code and city it leaves from.
        ///   - to: The code and city it goes to.
        ///   - departure: When it leaves.
        ///   - seat: The seat.
        ///   - gate: The gate, if known.
        /// - Returns: The pass.
        func pass(_ number: String, _ from: (String, String), _ to: (String, String),
                  _ departure: Date, _ seat: String, _ gate: String?) -> Pass {
            // Fixed-width fields, as on a real pass, so that the app can read it back.

            /// Fills text up with spaces, or cuts it, to a fixed width.
            ///
            /// - Parameters:
            ///   - text: The text.
            ///   - width: How many characters it must have.
            /// - Returns: The text at that width.
            func padded(_ text: String, _ width: Int) -> String {
                text.padding(toLength: width, withPad: " ", startingAt: 0)
            }
            let dayOfYear = calendar.ordinality(of: .day, in: .year, for: departure)!
            let barcode = "M1" + padded("MORGAN/ALEX", 20) + "E" + padded("K7QX2M", 7) + from.0 + to.0
                + padded(String(number.prefix(2)), 3) + padded(String(number.dropFirst(2)), 5) + String(format: "%03d", dayOfYear) + "Y"
                + String(repeating: "0", count: 4 - seat.count) + seat + "0001 100"
            return Pass(airline: "Vuelo Air", flightNumber: number, fromCode: from.0, fromCity: from.1,
                        toCode: to.0, toCity: to.1, departure: departure, arrival: departure.addingTimeInterval(3 * 3_600),
                        boarding: departure.addingTimeInterval(-40 * 60), passenger: "Alex Morgan", seat: seat,
                        gate: gate, barcode: barcode)
        }
        return [
            pass("VL715", ("LHR", "London"), ("JFK", "New York"), at(0, 10, 15), "3G", "B47"),
            pass("CZ234", ("AAL", "Aalborg"), ("YVR", "Vancouver"), at(0, 14, 40), "12A", "C2"),
            pass("VL208", ("LHR", "London"), ("CDG", "Paris"), at(9, 8, 5), "7C", nil),
            pass("VL901", ("LHR", "London"), ("CPT", "Cape Town"), at(21, 21, 30), "21F", nil),
            pass("VL902", ("LHR", "London"), ("JNB", "Johannesburg"), at(21, 23, 55), "18D", nil),
        ]
    }
}
#endif
