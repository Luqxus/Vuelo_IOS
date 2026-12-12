import Foundation

/// Fields readable from an IATA boarding pass barcode (BCBP). Times, gate and price are not encoded.
nonisolated struct BoardingPass: Equatable, Sendable {
    var passengerName: String
    var airlineCode: String
    var airlineName: String
    var flightNumber: String
    var fromCode: String
    var toCode: String
    var date: Date
    var seatClass: String
    var seat: String
    var bookingReference: String
    /// The barcode has no year and it was guessed: the date needs a check.
    var yearAssumed: Bool
    var airlineRecognised: Bool
    var barcode: PassBarcode?
}

/// Parser for IATA Resolution 792 boarding pass data (first leg).
nonisolated enum Bcbp {
    static func parse(_ raw: String, today: Date = .now) -> BoardingPass? {
        let c = Array(raw)
        guard c.count >= 58, c[0] == "M" else { return nil }
        func field(_ range: Range<Int>) -> String { String(c[range]).trimmingCharacters(in: .whitespaces) }

        let from = field(30..<33).uppercased()
        let to = field(33..<36).uppercased()
        let carrier = field(36..<39).uppercased()
        var number = String(field(39..<44).drop { $0 == "0" })
        if number.isEmpty { number = "0" }
        guard let julian = Int(field(44..<47)), (1...366).contains(julian),
              from.count == 3, to.count == 3, !carrier.isEmpty else { return nil }

        let (date, assumed) = flightDate(julian, issue: issueDate(c), today: today)
        return BoardingPass(
            passengerName: prettyName(field(2..<22)),
            airlineCode: carrier,
            airlineName: airlines[carrier] ?? carrier,
            flightNumber: carrier + number,
            fromCode: from, toCode: to, date: date,
            seatClass: seatClass(c[47], carrier: carrier),
            seat: String(field(48..<52).drop { $0 == "0" }),
            bookingReference: field(23..<30),
            yearAssumed: assumed,
            airlineRecognised: airlines[carrier] != nil
        )
    }

    /// Year digit and day of year of the "date of issue" field, when the airline fills it in.
    private static func issueDate(_ c: [Character]) -> (digit: Int, day: Int)? {
        guard c.count >= 71, c[60] == ">",
              let uniqueSize = Int(String(c[62..<64]), radix: 16), uniqueSize >= 8 else { return nil }
        let field = String(c[67..<71])
        guard field.allSatisfy({ $0.isASCII && $0.isNumber }),
              let digit = Int(field.prefix(1)), let day = Int(field.dropFirst()), (1...366).contains(day) else { return nil }
        return (digit, day)
    }

    /// The barcode stores only the day of the year. The year comes from the date of issue when there is one;
    /// otherwise it is a guess, and flagged as such.
    private static func flightDate(_ julian: Int, issue: (digit: Int, day: Int)?, today: Date) -> (Date, Bool) {
        let calendar = Calendar.utc
        func on(_ year: Int, _ day: Int) -> Date {
            let start = calendar.date(from: DateComponents(year: year, month: 1, day: 1))!
            let length = calendar.range(of: .day, in: .year, for: start)!.count
            return calendar.date(byAdding: .day, value: min(day, length) - 1, to: start)!
        }
        let thisYear = calendar.component(.year, from: today)
        if let issue {
            let issueYear = (thisYear - 5...thisYear + 4).first { $0 % 10 == issue.digit }!
            return (on(julian >= issue.day ? issueYear : issueYear + 1, julian), false)
        }
        var date = on(thisYear, julian)
        // A date far in the past is taken to be next year's flight
        if date < calendar.date(byAdding: .day, value: -180, to: calendar.startOfDay(for: today))! {
            date = on(thisYear + 1, julian)
        }
        return (date, true)
    }

    /// "LEBO/ANNAMRS" -> "Anna Lebo": the title airlines glue to the first name is dropped.
    private static func prettyName(_ name: String) -> String {
        let parts = name.split(separator: "/", maxSplits: 1, omittingEmptySubsequences: false).map(String.init)
        let first = parts.count == 2 ? removeTitle(parts[1]) : ""
        return [first, parts[0]].map(nameCase).filter { !$0.isEmpty }.joined(separator: " ")
    }

    private static func removeTitle(_ first: String) -> String {
        var tokens = first.split(separator: " ").map(String.init)
        if tokens.count > 1, titles.contains(tokens.last!.uppercased()) { tokens.removeLast() }
        // Attached to the name: only unambiguous titles ("Williams" ends in "MS" and must stay)
        if let last = tokens.last?.uppercased(),
           let title = ["MRS", "MISS", "MSTR", "MR"].first(where: { last.hasSuffix($0) && last.count - $0.count >= 2 }) {
            tokens[tokens.count - 1] = String(last.dropLast(title.count))
        }
        return tokens.joined(separator: " ")
    }

    /// "o'brien-smith" -> "O'Brien-Smith", "mcdonald" -> "McDonald".
    private static func nameCase(_ text: String) -> String {
        text.lowercased().split(separator: " ").map { word -> String in
            var result = "", part = ""
            func flush() {
                if part.count > 2, part.hasPrefix("mc") {
                    result += "Mc" + part.dropFirst(2).prefix(1).uppercased() + part.dropFirst(3)
                } else {
                    result += part.prefix(1).uppercased() + part.dropFirst()
                }
                part = ""
            }
            for ch in word {
                if ch == "-" || ch == "'" { flush(); result.append(ch) } else { part.append(ch) }
            }
            flush()
            return result
        }.joined(separator: " ")
    }

    /// The compartment letter says little about the cabin; single-cabin airlines are always economy.
    private static func seatClass(_ letter: Character, carrier: String) -> String {
        if singleCabin.contains(carrier) { return SeatClass.economy }
        switch letter.uppercased() {
        case "F", "A", "P": return SeatClass.first
        case "J", "C", "D", "I", "Z", "R": return SeatClass.business
        case "W", "E", "N": return SeatClass.premiumEconomy
        default: return SeatClass.economy
        }
    }

    private static let titles: Set<String> = ["MR", "MRS", "MS", "MISS", "MSTR", "DR", "PROF"]
    private static let singleCabin: Set<String> = ["FA", "JE", "MN", "FR", "U2", "W6", "WN", "NK", "F9", "G4", "LS"]
    private static let airlines: [String: String] = [
        "SQ": "Singapore Airlines", "CX": "Cathay Pacific", "QR": "Qatar Airways", "EK": "Emirates",
        "QF": "Qantas", "NZ": "Air New Zealand", "JL": "Japan Airlines", "NH": "ANA",
        "AC": "Air Canada", "BA": "British Airways", "AF": "Air France", "KL": "KLM",
        "LH": "Lufthansa", "LX": "Swiss", "TK": "Turkish Airlines", "EY": "Etihad Airways",
        "AA": "American Airlines", "DL": "Delta Air Lines", "UA": "United Airlines", "WN": "Southwest Airlines",
        "VA": "Virgin Australia", "TG": "Thai Airways", "MH": "Malaysia Airlines", "KE": "Korean Air",
        "OZ": "Asiana Airlines", "AI": "Air India", "ET": "Ethiopian Airlines", "SA": "South African Airways",
        "KQ": "Kenya Airways", "FA": "FlySafair", "4Z": "Airlink", "JE": "Mango", "MN": "Kulula", "FR": "Ryanair",
        "U2": "easyJet", "W6": "Wizz Air", "NK": "Spirit Airlines", "F9": "Frontier Airlines", "G4": "Allegiant Air",
        "LS": "Jet2", "IB": "Iberia", "AZ": "ITA Airways", "VS": "Virgin Atlantic",
    ]
}
