import Foundation
import Testing
@testable import vuelo

private final class CountingSource: FlightStatusSource {
    var calls: [String] = []
    var answer: Result<FlightStatus?, FlightStatusError> = .success(SampleFlightStatusSource.enroute)

    func status(flight: String, from: String, to: String, date: String) async throws -> FlightStatus? {
        calls.append("\(flight) \(from) \(to) \(date)")
        return try answer.get()
    }
}

struct FlightStatusTests {
    private let pass = Pass.samples(from: Date(timeIntervalSince1970: 1_797_206_400))[0]

    @Test func anAnswerIsRememberedForAWhile() async {
        let source = CountingSource()
        var time = pass.departure
        let tracker = FlightTracker(source: source, now: { time })
        _ = await tracker.tracking(of: pass)
        _ = await tracker.tracking(of: pass, fresh: true)
        #expect(source.calls == ["VL715 LHR JFK 2026-12-14"])
        time += 61
        _ = await tracker.tracking(of: pass, fresh: true)
        #expect(source.calls.count == 2)
    }

    @Test func nothingIsBoughtForFlightsOutOfRange() async {
        let source = CountingSource()
        var time = pass.departure.addingTimeInterval(-3 * 86_400)
        let tracker = FlightTracker(source: source, now: { time })
        #expect(await tracker.tracking(of: pass) == .notYet)
        time = pass.departure.addingTimeInterval(20 * 86_400)
        #expect(await tracker.tracking(of: pass) == .over)
        #expect(source.calls.isEmpty)
    }

    @Test func aFailureIsTriedAgain() async {
        let source = CountingSource()
        source.answer = .failure(.unavailable)
        let tracker = FlightTracker(source: source, now: { pass.departure })
        #expect(await tracker.tracking(of: pass) == .failed)
        source.answer = .success(nil)
        #expect(await tracker.tracking(of: pass) == .notFound)
    }

    @Test func theFunctionsAnswerIsRead() throws {
        let body = #"{"found":true,"state":"enroute","diverted":false,"gate":"B12","departs":"2026-12-14T10:40:00Z","positions":[{"latitude":51,"longitude":-1,"altitude":37000,"speed":488,"heading":280}]}"#
        let status = try #require(try AppwriteFlightStatusSource.decode(body, code: 200))
        #expect(status.gate == "B12" && status.positions.first?.altitude == 37_000)
        #expect(try AppwriteFlightStatusSource.decode(#"{"found":false}"#, code: 200) == nil)
        #expect(throws: FlightStatusError.notSetUp) { try AppwriteFlightStatusSource.decode("{}", code: 501) }
        #expect(throws: FlightStatusError.unavailable) { try AppwriteFlightStatusSource.decode("{}", code: 502) }
    }

    @Test func liveTimesAndGatesReplaceThePrintedOnes() async {
        var live = SampleFlightStatusSource.enroute
        live.state = .scheduled
        live.departs = pass.departure.addingTimeInterval(1_500)
        let steps = FlightStep.steps(for: pass, live: live, now: pass.departure.addingTimeInterval(-7_200),
                                     timeZone: TimeZone(identifier: "GMT")!)
        #expect(steps.map(\.status) == [.minutes(80), .late(25), .late(10)])
        #expect(steps[1].time == live.departs)

        let viewModel = FlightViewModel(pass: pass, tracker: FlightTracker(source: SampleFlightStatusSource(),
                                                                          now: { pass.departure }))
        await viewModel.load()
        #expect(viewModel.gate == "B12" && viewModel.oldGate == "B47")
    }
}
