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

extension Pass {
    /// The flight itself, whatever has been learnt of its gate and times since.
    nonisolated func isSameFlight(as other: Pass) -> Bool {
        id == other.id && flightNumber == other.flightNumber && fromCode == other.fromCode && toCode == other.toCode
    }
}

nonisolated enum FlightStatusError: Error, Equatable {
    /// Tracking hasn't been set up in the project, or not for this account.
    case notSetUp
    case unavailable
}

/// Where flight status comes from.
protocol FlightStatusSource {
    /// Nil when no such flight is known. `date` is the departure day at the airport, "yyyy-MM-dd".
    func status(flight: String, from: String, to: String, date: String) async throws -> FlightStatus?
}

struct NoFlightStatusSource: FlightStatusSource {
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
    /// How late each flight runs, as last heard.
    let live: LiveDetailsStore
    private let didHear: (Pass, FlightStatus) -> Void

    /// `didHear` is told of every answer, so that the gate and terminal can be saved with the pass.
    init(source: any FlightStatusSource = NoFlightStatusSource(), weather: WeatherTracker = WeatherTracker(),
         live: LiveDetailsStore = LiveDetailsStore(), didHear: @escaping (Pass, FlightStatus) -> Void = { _, _ in },
         now: @escaping () -> Date = Date.init) {
        self.source = source
        self.weather = weather
        self.live = live
        self.didHear = didHear
        self.now = now
    }

    /// `fresh` asks again sooner, though never twice within a minute.
    func tracking(of pass: Pass, fresh: Bool = false) async -> FlightTracking {
        // The pass's clock is the airport's, so these limits are only good to a day or so.
        let ahead = pass.departure.timeIntervalSince(now())
        if ahead > 2 * 86_400 { return .notYet }
        if ahead < -9 * 86_400 { return .over }
        // A new gate saved with the pass is still the same flight.
        if let entry = cache[pass.id], entry.pass.isSameFlight(as: pass),
           now().timeIntervalSince(entry.at) < lifetime(of: entry.result, fresh: fresh) {
            return entry.result
        }
        let result: FlightTracking
        do {
            let status = try await source.status(flight: pass.flightNumber, from: pass.fromCode, to: pass.toCode,
                                                 date: Self.day(pass.departure))
            result = status.map(FlightTracking.live) ?? .notFound
            if let status {
                live.record(status, for: pass)
                didHear(pass, status)
            }
        } catch FlightStatusError.notSetUp {
            return .notSetUp
        } catch {
            return .failed
        }
        cache[pass.id] = (pass, result, now())
        return result
    }

    private func lifetime(of result: FlightTracking, fresh: Bool) -> TimeInterval {
        if fresh { return 60 }
        if case .live(let status) = result, status.state == .enroute { return 180 }
        return 900
    }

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
                                                    time: status?.arrives ?? pass.arrival ?? pass.departure) {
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
