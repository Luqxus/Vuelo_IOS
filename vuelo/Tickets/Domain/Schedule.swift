import Foundation

nonisolated extension Calendar {
    /// Flight dates and clock times are held in UTC, so the phone's own zone never shifts them.
    static let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()
}

nonisolated enum FlightSchedule {
    /// Turns a date and two clock times, each local to its airport, into the exact departure and arrival.
    /// The arrival is on the first day that makes the flight long enough for the distance.
    static func resolve(date: Date, departs: Date, arrives: Date, from: String, to: String) -> (Date, Date) {
        let departure = moment(date, departs, Airports.zone(of: from))
        var arrival = moment(date, arrives, Airports.zone(of: to))
        let shortest = shortestFlight(from, to)
        while arrival <= departure || arrival.timeIntervalSince(departure) < shortest {
            arrival.addTimeInterval(86_400)
        }
        return (departure, arrival)
    }

    private static func moment(_ date: Date, _ time: Date, _ zone: TimeZone) -> Date {
        var parts = Calendar.utc.dateComponents([.year, .month, .day], from: date)
        let clock = Calendar.utc.dateComponents([.hour, .minute], from: time)
        parts.hour = clock.hour
        parts.minute = clock.minute
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar.date(from: parts)!
    }

    /// Seconds a jet needs at 1000 km/h in a straight line; zero if an airport is unknown.
    private static func shortestFlight(_ from: String, _ to: String) -> TimeInterval {
        guard let a = Airports.find(from), let b = Airports.find(to) else { return 0 }
        let f1 = a.lat * .pi / 180, f2 = b.lat * .pi / 180
        let dLat = sin((f2 - f1) / 2), dLon = sin((b.lon - a.lon) * .pi / 360)
        let h = dLat * dLat + cos(f1) * cos(f2) * dLon * dLon
        let km = 2 * 6371 * asin(min(max(h, 0), 1).squareRoot())
        return km / 1000 * 3600
    }
}
