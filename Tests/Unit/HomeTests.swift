import Foundation
import Testing
@testable import vuelo

struct StackLayoutTests {
    @Test func theOpenCardKeepsItsPlaceAndThoseBelowSlideDown() {
        let offsets = (0..<5).map { StackLayout.offset(of: $0, open: 1) }
        #expect(offsets == [8, 68, 476, 536, 596])
    }

    @Test func allClosedCardsAreEvenlySpaced() {
        #expect((0..<3).map { StackLayout.offset(of: $0, open: nil) } == [8, 68, 128])
    }

    @Test func onlyACardNearTheBottomScrolls() {
        #expect(StackLayout.scroll(open: 3, current: 0, viewport: 704) == 0)
        #expect(StackLayout.scroll(open: 4, current: 0, viewport: 704) == 56)
    }

    @Test func aShortScreenNeverScrollsPastTheCardsTop() {
        #expect(StackLayout.scroll(open: 1, current: 0, viewport: 300) == 60)
    }
}

struct HomeViewModelTests {
    private struct BrokenStore: PassStore {
        func load() throws -> PassArchive { throw CocoaError(.fileReadCorruptFile) }
        func save(_ archive: PassArchive) throws {}
    }

    @Test func passesAreInDepartureOrderWithTheFirstOpen() {
        let model = HomeViewModel(store: InMemoryPassStore(Pass.samples().reversed()))
        #expect(model.passes.map(\.flightNumber) == ["VL715", "CZ234", "VL208", "VL901", "VL902"])
        #expect(model.openIndex == 0)
    }

    @Test func expiredPassesGoBelowTheUpcomingOnesLatestFirst() {
        let later = Pass.samples()[0].departure.addingTimeInterval(12 * 86_400)
        let model = HomeViewModel(store: InMemoryPassStore(Pass.samples()), now: { later })
        #expect(model.passes.map(\.flightNumber) == ["VL901", "VL902", "VL208", "CZ234", "VL715"])
        #expect(model.passes.map(model.isExpired) == [false, false, true, true, true])
        #expect(model.openID == model.passes.first?.id)
    }

    @Test func aPassExpiresTheDayAfterItLands() {
        let gmt = TimeZone(identifier: "GMT")!
        var pass = Pass.samples()[0]
        let landing = Date(timeIntervalSince1970: 1_797_163_200) // 13 Dec 2026, 12:00 GMT
        pass.arrival = landing
        #expect(!pass.isExpired(today: landing.addingTimeInterval(11 * 3_600), timeZone: gmt))
        #expect(pass.isExpired(today: landing.addingTimeInterval(13 * 3_600), timeZone: gmt))
    }

    @Test func aPassWithNoLandingTimeExpiresTwoDaysAfterTakeOff() {
        let gmt = TimeZone(identifier: "GMT")!
        var pass = Pass.samples()[0]
        pass.arrival = nil
        // Midnight GMT of the day after take-off is still the day a night flight lands.
        #expect(!pass.isExpired(today: pass.departure.addingTimeInterval(36 * 3_600), timeZone: gmt))
        #expect(pass.isExpired(today: pass.departure.addingTimeInterval(3 * 86_400), timeZone: gmt))
    }

    @Test func tappingOpensAPassAndTappingItAgainClosesIt() {
        let model = HomeViewModel(store: InMemoryPassStore(Pass.samples()))
        model.tap(model.passes[2])
        #expect(model.openIndex == 2)
        model.tap(model.passes[2])
        #expect(model.openIndex == nil)
    }

    @Test func aStoreThatCannotBeReadIsReported() {
        #expect(HomeViewModel(store: BrokenStore()).loadFailed)
    }

    @Test func todayIsTheOnlyDayWithoutADate() {
        let now = Date(timeIntervalSince1970: 1_797_163_200) // 13 Dec 2026, 12:00 GMT
        let gmt = TimeZone(identifier: "GMT")!
        #expect(PassFormat.day(now, today: now, timeZone: gmt) == "TODAY")
        #expect(PassFormat.day(now.addingTimeInterval(86_400), today: now, timeZone: gmt) == "14 DEC")
    }
}
