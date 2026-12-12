import Foundation

nonisolated extension Date {
    /// The moment as read at the airport, in the Android app's patterns ("MMM d, HH:mm", "EEE, d MMM").
    func at(_ code: String, _ pattern: String) -> String { text(pattern, Airports.zone(of: code)) }

    func text(_ pattern: String, _ zone: TimeZone = .gmt) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = zone
        formatter.dateFormat = pattern
        return formatter.string(from: self)
    }
}

/// Where a flight is by its schedule alone (there is no live data yet).
nonisolated enum FlightPhase {
    case scheduled, boarding, inFlight, landed

    init(_ ticket: Ticket, now: Date = .now) {
        if now >= ticket.arrival { self = .landed }
        else if now >= ticket.departure { self = .inFlight }
        else if now >= ticket.departure.addingTimeInterval(-3 * 3600) { self = .boarding }
        else { self = .scheduled }
    }

    /// Nothing is shown on a card while in flight, as on Android.
    var label: String? {
        switch self {
        case .scheduled: "On time"
        case .boarding: "Boarding"
        case .inFlight: nil
        case .landed: "Landed"
        }
    }
}
