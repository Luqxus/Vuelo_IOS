import Foundation

/// The first leg of a bar-coded boarding pass (IATA Resolution 792), whose fields have fixed widths.
nonisolated struct Bcbp: Equatable {
    var passenger: String
    var bookingReference: String
    var fromCode: String
    var toCode: String
    var carrier: String
    var flightNumber: String
    /// Day of the year. A pass carries no year.
    var dayOfYear: Int
    var seatClass: String
    var seat: String

    init?(_ text: String) {
        let characters = Array(text)
        guard characters.count >= 58, characters[0] == "M", characters[1].isNumber,
              text.allSatisfy(\.isASCII) else { return nil }

        /// Reads one field of the barcode, which are all of a fixed width.
        ///
        /// - Parameters:
        ///   - start: Where it begins.
        ///   - length: How many characters it has.
        /// - Returns: The field without the spaces around it.
        func field(_ start: Int, _ length: Int) -> String {
            String(characters[start..<start + length]).trimmingCharacters(in: .whitespaces)
        }

        /// Checks that text looks like an airport code.
        ///
        /// - Parameter code: The text.
        /// - Returns: True for three capital letters.
        func isAirport(_ code: String) -> Bool {
            code.count == 3 && code.allSatisfy { $0.isUppercase }
        }
        fromCode = field(30, 3)
        toCode = field(33, 3)
        carrier = field(36, 3)
        let number = Self.dropLeadingZeros(field(39, 5))
        guard isAirport(fromCode), isAirport(toCode), !carrier.isEmpty, !number.isEmpty,
              let day = Int(field(44, 3)), (1...366).contains(day) else { return nil }
        flightNumber = carrier + number
        dayOfYear = day
        passenger = Self.name(field(2, 20))
        bookingReference = field(23, 7)
        seatClass = Self.seatClass(field(47, 1), carrier: carrier)
        seat = Self.dropLeadingZeros(field(48, 4))
    }

    /// The flight's date: the year that puts it closest to `today`. Midnight GMT, as `Pass` keeps times.
    ///
    /// - Parameter today: The day to count from.
    /// - Returns: Midnight GMT on that day.
    func date(near today: Date) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "GMT")!
        let year = calendar.component(.year, from: today)
        let candidates = (year - 1...year + 1).compactMap { year -> Date? in
            guard let start = calendar.date(from: DateComponents(year: year, month: 1, day: 1)) else { return nil }
            return calendar.date(byAdding: .day, value: dayOfYear - 1, to: start)
        }
        return candidates.min { abs($0.timeIntervalSince(today)) < abs($1.timeIntervalSince(today)) } ?? today
    }

    /// Removes the zeros that pad a number, as in "0012".
    ///
    /// - Parameter text: The number.
    /// - Returns: The number without them.
    private static func dropLeadingZeros(_ text: String) -> String {
        String(text.drop { $0 == "0" })
    }

    /// "MORGAN/ALEX MR" and "MORGAN/ALEXMR" become "Alex Morgan".
    ///
    /// - Parameter raw: The name in the barcode.
    /// - Returns: The name as people write it.
    private static func name(_ raw: String) -> String {
        let parts = raw.split(separator: "/", maxSplits: 1).map(String.init)
        var given = parts.count > 1 ? parts[1].split(separator: " ").map(String.init) : []
        if given.count > 1, ["MR", "MRS", "MS", "MISS", "MSTR", "DR"].contains(given.last) {
            given.removeLast()
        } else if let last = given.last,
                  // "MS" and "DR" end too many real names to be cut from one.
                  let title = ["MSTR", "MISS", "MRS", "MR"].first(where: { last.hasSuffix($0) }),
                  last.count - title.count >= 3 {
            given[given.count - 1] = String(last.dropLast(title.count))
        }
        return (given + parts.prefix(1)).joined(separator: " ").capitalized
    }

    /// Airlines with one cabin, whose fare letters say nothing about where you sit.
    private static let economyOnly: Set<String> = ["FA", "MN", "FR", "U2"]

    /// Works out the seat class from the fare letter. Airlines with one cabin are always economy.
    ///
    /// - Parameters:
    ///   - code: The fare letter.
    ///   - carrier: The airline's code.
    /// - Returns: One of the names in `SeatClass`.
    private static func seatClass(_ code: String, carrier: String) -> String {
        guard !economyOnly.contains(carrier) else { return SeatClass.economy }
        return switch code {
        case "F", "A", "P": SeatClass.first
        case "J", "C", "D", "I", "Z": SeatClass.business
        case "W": SeatClass.premiumEconomy
        default: SeatClass.economy
        }
    }
}

nonisolated enum SeatClass {
    static let economy = "Economy"
    static let premiumEconomy = "Premium Economy"
    static let business = "Business"
    static let first = "First"
    static let all = [economy, premiumEconomy, business, first]
}
