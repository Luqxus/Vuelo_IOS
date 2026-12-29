import Foundation
import Observation
import SwiftUI

/// What is known about a flight beyond what is printed on the pass.
nonisolated struct FlightStatus: Codable, Equatable {
    enum State: String, Codable { case scheduled, enroute, landed, cancelled }

    struct Position: Codable, Equatable {
        var latitude: Double
        var longitude: Double
        /// In feet.
        var altitude: Int
        /// In knots.
        var speed: Int
        var heading: Int?
    }

    var state: State
    var diverted = false
    var gate: String?
    var terminal: String?
    var arrivalGate: String?
    var arrivalTerminal: String?
    /// In seconds; negative when early.
    var departureDelay: Int?
    var arrivalDelay: Int?
    /// Each airport's own clock, kept as GMT like the times on a pass.
    var departs: Date?
    var arrives: Date?
    /// The real moment of arrival, for counting down to it.
    var eta: Date?
    var progress: Int?
    /// The type's code, such as "A359".
    var aircraft: String?
    var tail: String?
    /// In nautical miles.
    var distanceFlown: Int?
    var positions: [Position] = []
}

nonisolated enum FlightStatusError: Error, Equatable {
    /// Tracking hasn't been set up in the project, or not for this account.
    case notSetUp
    case unavailable
}

/// Where flight status comes from.
protocol FlightStatusSource {
    /// Looks a flight up.
    ///
    /// - Parameters:
    ///   - flight: The flight number.
    ///   - from: The code of the airport it leaves from.
    ///   - to: The code of the airport it goes to.
    ///   - date: The departure day at the airport, "yyyy-MM-dd".
    /// - Returns: The status, or nil when no such flight is known.
    func status(flight: String, from: String, to: String, date: String) async throws -> FlightStatus?
}

struct NoFlightStatusSource: FlightStatusSource {
    /// Always fails, as there is nowhere to ask.
    ///
    /// - Parameters:
    ///   - flight: Not used.
    ///   - from: Not used.
    ///   - to: Not used.
    ///   - date: Not used.
    /// - Returns: Never returns.
    func status(flight: String, from: String, to: String, date: String) async throws -> FlightStatus? {
        throw FlightStatusError.notSetUp
    }
}

nonisolated enum FlightTracking: Equatable {
    case loading
    case live(FlightStatus)
    /// Too far ahead to be tracked.
    case notYet
    /// Too long ago to be looked up.
    case over
    case notFound
    case notSetUp
    case failed
}

/// Looks flights up, remembering answers: every lookup costs money.
final class FlightTracker {
    private let source: any FlightStatusSource
    private let now: () -> Date
    private var cache: [Pass.ID: (pass: Pass, result: FlightTracking, at: Date)] = [:]

    /// Weather at each end, which needs no flight to be tracked.
    let weather: WeatherTracker

    init(source: any FlightStatusSource = NoFlightStatusSource(), weather: WeatherTracker = WeatherTracker(),
         now: @escaping () -> Date = Date.init) {
        self.source = source
        self.weather = weather
        self.now = now
    }

    /// Finds out about a pass's flight. A recent answer is used again, as each lookup is billed.
    ///
    /// - Parameters:
    ///   - pass: The pass.
    ///   - fresh: Whether to ask again sooner, though never twice within a minute.
    /// - Returns: What is known about the flight.
    func tracking(of pass: Pass, fresh: Bool = false) async -> FlightTracking {
        // The pass's clock is the airport's, so these limits are only good to a day or so.
        let ahead = pass.departure.timeIntervalSince(now())
        if ahead > 2 * 86_400 { return .notYet }
        if ahead < -9 * 86_400 { return .over }
        if let entry = cache[pass.id], entry.pass == pass,
           now().timeIntervalSince(entry.at) < lifetime(of: entry.result, fresh: fresh) {
            return entry.result
        }
        let result: FlightTracking
        do {
            let status = try await source.status(flight: pass.flightNumber, from: pass.fromCode, to: pass.toCode,
                                                 date: Self.day(pass.departure))
            result = status.map(FlightTracking.live) ?? .notFound
        } catch FlightStatusError.notSetUp {
            return .notSetUp
        } catch {
            return .failed
        }
        cache[pass.id] = (pass, result, now())
        return result
    }

    /// Decides how long an answer can be used again.
    ///
    /// - Parameters:
    ///   - result: The answer.
    ///   - fresh: Whether the person asked for the latest.
    /// - Returns: The time in seconds: shorter while the plane is in the air.
    private func lifetime(of result: FlightTracking, fresh: Bool) -> TimeInterval {
        if fresh { return 60 }
        if case .live(let status) = result, status.state == .enroute { return 180 }
        return 900
    }

    /// Writes a date the way the flight lookup expects.
    ///
    /// - Parameter date: The date.
    /// - Returns: The day, as "yyyy-MM-dd".
    private static func day(_ date: Date) -> String {
        date.formatted(.iso8601.year().month().day())
    }
}

@Observable
final class FlightViewModel {
    let pass: Pass
    private(set) var tracking = FlightTracking.loading
    /// The departure and arrival airports, as far as their positions are known.
    private(set) var airports: [AirportWeather] = []
    @ObservationIgnored private let tracker: FlightTracker

    init(pass: Pass, tracker: FlightTracker) {
        self.pass = pass
        self.tracker = tracker
    }

    var status: FlightStatus? {
        if case .live(let status) = tracking { status } else { nil }
    }

    var gate: String? { status?.gate ?? pass.gate }
    var terminal: String? { status?.terminal ?? pass.terminal }

    /// The gate printed on the pass, when the flight has since moved.
    var oldGate: String? {
        guard let printed = pass.gate, let live = status?.gate, printed != live else { return nil }
        return printed
    }

    /// Finds out about the flight and shows it.
    ///
    /// - Parameter fresh: Whether to ask again sooner, as when the person pulls to refresh.
    func load(fresh: Bool = false) async {
        tracking = await tracker.tracking(of: pass, fresh: fresh)
    }

    /// After `load`, so that a delayed flight gets the weather for its new times.
    func loadWeather() async {
        var found: [AirportWeather] = []
        if let spot = await tracker.weather.weather(at: pass.fromCode, end: .departure,
                                                    time: status?.departs ?? pass.departure) {
            found.append(spot)
        }
        if let spot = await tracker.weather.weather(at: pass.toCode, end: .arrival,
                                                    time: status?.arrives ?? pass.arrival) {
            found.append(spot)
        }
        airports = found
    }

    /// Why there is nothing live to show.
    var message: LocalizedStringKey? {
        switch tracking {
        case .loading, .live: nil
        case .notYet: "Live tracking starts two days before departure."
        case .over: "This flight is too old to track."
        case .notFound: "No live information for this flight."
        case .notSetUp: "Flight tracking isn't set up yet."
        case .failed: "Couldn't get flight information. Pull down to try again."
        }
    }
}

#if DEBUG
/// A made-up flight, partway across, for previews and UI tests.
struct SampleFlightStatusSource: FlightStatusSource {
    /// Gives a made-up flight that is in the air.
    ///
    /// - Parameters:
    ///   - flight: Not used.
    ///   - from: Not used.
    ///   - to: Not used.
    ///   - date: Not used.
    /// - Returns: The made-up status.
    func status(flight: String, from: String, to: String, date: String) async throws -> FlightStatus? {
        Self.enroute
    }

    static let enroute: FlightStatus = {
        let positions = (0...44).map { step in
            let part = Double(step) / 80
            return FlightStatus.Position(latitude: 51.47 - 10.8 * part + 14 * sin(.pi * part),
                                         longitude: -0.45 - 73.3 * part,
                                         altitude: min(37_000, step * 4_600), speed: min(488, 180 + step * 40),
                                         heading: 285)
        }
        return FlightStatus(state: .enroute, gate: "B12", terminal: "5", arrivalGate: "8", arrivalTerminal: "7",
                            departureDelay: 1_500, arrivalDelay: 600, departs: nil, arrives: nil,
                            eta: .now.addingTimeInterval(3 * 3_600 + 31 * 60), progress: 55,
                            aircraft: "A359", tail: "G-VUEL", distanceFlown: 1_650, positions: positions)
    }()
}
#endif
