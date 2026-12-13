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
