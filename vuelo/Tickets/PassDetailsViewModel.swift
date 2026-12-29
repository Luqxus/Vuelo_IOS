import Foundation
import Observation

/// An entry for the calendar, in the phone's own clock.
nonisolated struct FlightEvent: Equatable {
    let title: String
    let start: Date
    let end: Date
    let location: String

    /// A pass gives each airport's own clock. The event shows those times as printed, whatever zone
    /// the phone is in, so they are read as the phone's clock.
    init(pass: Pass, timeZone: TimeZone = .current) {
        /// Moves a time from the pass's clock to the phone's, so that the calendar shows the same hour.
        ///
        /// - Parameter date: The time on the pass.
        /// - Returns: The same hour in the phone's time zone.
        func local(_ date: Date) -> Date {
            date.addingTimeInterval(-TimeInterval(timeZone.secondsFromGMT(for: date)))
        }
        title = "\(pass.flightNumber) \(pass.fromCode) → \(pass.toCode)"
        start = local(pass.departure)
        // Flying west, the landing clock can read earlier than take-off.
        end = pass.arrival > pass.departure ? local(pass.arrival) : local(pass.departure).addingTimeInterval(3_600)
        location = pass.fromAirport.isEmpty ? pass.fromCity : pass.fromAirport
    }
}

@Observable
final class PassDetailsViewModel {
    enum Screen: Identifiable {
        case flight, stats
        var id: Self { self }
    }

    let pass: Pass
    /// An expired pass is only there to look at: it has no menu.
    let isExpired: Bool
    var screen: Screen?
    var isConfirmingDelete = false
    var isSaving = false
    var isAddingToCalendar = false
    private(set) var deleteFailed = false

    @ObservationIgnored private let onDelete: (Pass.ID) throws -> Void

    @ObservationIgnored private let flights: FlightTracker

    init(pass: Pass, flights: FlightTracker = FlightTracker(), now: Date = .now,
         onDelete: @escaping (Pass.ID) throws -> Void) {
        self.pass = pass
        isExpired = pass.isExpired(today: now)
        self.flights = flights
        self.onDelete = onDelete
    }

    /// Makes the view model that tracks the flight.
    ///
    /// - Returns: A new view model.
    func flight() -> FlightViewModel { FlightViewModel(pass: pass, tracker: flights) }

    var event: FlightEvent { FlightEvent(pass: pass) }

    /// Deletes the pass.
    ///
    /// - Returns: True when the pass is gone.
    func delete() -> Bool {
        isConfirmingDelete = false
        do {
            try onDelete(pass.id)
            return true
        } catch {
            deleteFailed = true
            return false
        }
    }
}
