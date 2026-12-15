import Foundation
import Testing
@testable import vuelo

struct PassDetailsTests {
    private let gmt = TimeZone(identifier: "GMT")!
    private let pass = Pass.samples(from: Date(timeIntervalSince1970: 1_797_000_000))[0]

    @Test func theTimelineCountsDownToBoardingAndTakeOff() {
        let now = pass.departure.addingTimeInterval(-64 * 60)
        let steps = FlightStep.steps(for: pass, now: now, timeZone: gmt)
        #expect(steps.map(\.kind) == [.boarding, .takeOff, .land])
        #expect(steps.map(\.status) == [.minutes(24), .minutes(64), nil])
    }

    @Test func whatHasHappenedIsDone() {
        let steps = FlightStep.steps(for: pass, now: pass.departure, timeZone: gmt)
        #expect(steps.map(\.status) == [.done, .done, nil])
    }

    @Test func theCalendarShowsThePrintedTime() {
        let zone = TimeZone(secondsFromGMT: 2 * 3_600)!
        let event = FlightEvent(pass: pass, timeZone: zone)
        #expect(event.start == pass.departure.addingTimeInterval(-2 * 3_600))
        #expect(event.end > event.start)
    }

    @Test func aLandingClockBeforeTakeOffStillMakesAnEvent() {
        var west = pass
        west.arrival = west.departure.addingTimeInterval(-3_600)
        let event = FlightEvent(pass: west, timeZone: gmt)
        #expect(event.end == event.start.addingTimeInterval(3_600))
    }

    @Test func onlyAPassThatIsOverCountsAsExpired() {
        let later = pass.departure.addingTimeInterval(4 * 86_400)
        #expect(!PassDetailsViewModel(pass: pass, now: pass.departure) { _ in }.isExpired)
        #expect(PassDetailsViewModel(pass: pass, now: later) { _ in }.isExpired)
    }

    @Test func deletingTheOpenPassOpensTheFirst() throws {
        let passes = Pass.samples()
        let home = HomeViewModel(store: InMemoryPassStore(passes))
        home.tap(passes[2])
        #expect(home.detailsViewModel(for: passes[2]).delete())
        #expect(home.passes.count == 4 && home.openID == home.passes.first?.id)
    }
}
