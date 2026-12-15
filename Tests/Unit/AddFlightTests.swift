import Foundation
import Testing
@testable import vuelo

/// A made-up pass, field by field.
private let code = "M1" + "MORGAN/ALEX MR      " + "E" + "K7QX2M " + "LHR" + "JFK" + "VL " + "0715 " + "352" + "J" + "003G" + "0001 " + "1" + "00"

/// 13 December 2026, 12:00 GMT.
private let today = Date(timeIntervalSince1970: 1_797_163_200)

private struct FakeReader: BarcodeReader {
    var found: [String]
    func barcodes(in file: Data) async -> [String] { found }
}

struct BcbpTests {
    @Test func readsEveryField() throws {
        let pass = try #require(Bcbp(code))
        #expect(pass.passenger == "Alex Morgan")
        #expect(pass.bookingReference == "K7QX2M")
        #expect((pass.fromCode, pass.toCode) == ("LHR", "JFK"))
        #expect(pass.flightNumber == "VL715")
        #expect(pass.seatClass == "Business")
        #expect(pass.seat == "3G")
        #expect(PassFormat.day(pass.date(near: today), today: .distantPast) == "18 DEC")
    }

    @Test(arguments: [("ALEXMR", "Alex Morgan"), ("ALEXMRS", "Alex Morgan"), ("AMR", "Amr Morgan"), ("ADAMS", "Adams Morgan")])
    func aTitleJoinedToTheNameIsDropped(given: String, expected: String) throws {
        let joined = code.replacingOccurrences(of: "ALEX MR      ", with: given.padding(toLength: 13, withPad: " ", startingAt: 0))
        #expect(try #require(Bcbp(joined)).passenger == expected)
    }

    @Test func aOneCabinAirlinesFareLetterIsNotItsClass() throws {
        let fare = code.replacingOccurrences(of: "VL 0715 352J", with: "FA 0351 046Z")
        #expect(try #require(Bcbp(fare)).seatClass == SeatClass.economy)
    }

    @Test func theSamplePassesCanBeReadBack() throws {
        for sample in Pass.samples(from: today) {
            let pass = try #require(Bcbp(sample.barcode))
            #expect(pass.flightNumber == sample.flightNumber)
            #expect(pass.seat == sample.seat)
            #expect(pass.passenger == sample.passenger)
        }
    }

    @Test(arguments: ["", "https://example.com/boarding-pass-for-your-flight-to-new-york-today", String(code.prefix(40))])
    func otherBarcodesAreRefused(text: String) {
        #expect(Bcbp(text) == nil)
    }

    @Test func aJanuaryFlightReadInDecemberIsNextYear() throws {
        let january = code.replacingOccurrences(of: "352J", with: "003J")
        let date = try #require(Bcbp(january)).date(near: today)
        #expect(Calendar(identifier: .gregorian).component(.year, from: date) == 2027)
    }
}

struct AddFlightViewModelTests {
    private final class Saved {
        var pass: Pass?
    }

    private func model(reading found: [String] = [], saved: Saved = Saved()) -> AddFlightViewModel {
        AddFlightViewModel(reader: FakeReader(found: found), now: { today }) { saved.pass = $0 }
    }

    @Test func aBoardingPassLeadsToCheckingItsDetails() async {
        let model = model(reading: ["not a pass", code])
        await model.read(file: Data())
        #expect(model.step == .details)
        #expect(model.draft?.fromCity == "London")
        #expect(model.draft?.toAirport == "John F. Kennedy")
        #expect(model.draft?.airline == "Vuelo Air")
    }

    @Test func aFileWithoutAPassSaysSo() async {
        let model = model()
        await model.read(file: nil)
        #expect(model.step == .noPass)
    }

    @Test func savingNeedsBothTimes() {
        let saved = Saved()
        let model = model(saved: saved)
        model.read(codes: [code])
        model.departs = "1015"
        #expect(!model.save())
        #expect(model.showsMissing)
        #expect(saved.pass == nil)
    }

    @Test func anEarlierArrivalIsTheNextDay() throws {
        let saved = Saved()
        let model = model(saved: saved)
        model.read(codes: [code])
        model.departs = "2130"
        model.arrives = "0805"
        #expect(model.save())
        let pass = try #require(saved.pass)
        #expect(PassFormat.time(pass.departure) == "21:30")
        #expect(pass.arrival?.timeIntervalSince(pass.departure) == 10 * 3_600 + 35 * 60)
    }

    @Test func aFlightCanBeSavedWithoutALandingTime() throws {
        let saved = Saved()
        let model = model(saved: saved)
        model.read(codes: [code])
        model.departs = "2130"
        #expect(model.save())
        #expect(try #require(saved.pass).arrival == nil)
    }

    @Test func aHalfTypedLandingTimeIsNotSaved() {
        let saved = Saved()
        let model = model(saved: saved)
        model.read(codes: [code])
        model.departs = "2130"
        model.arrives = "08"
        #expect(!model.save() && model.showsMissing)
        #expect(saved.pass == nil)
    }

    @Test func typedDigitsBecomeATime() {
        #expect(AddFlightViewModel.formatTime("915") == "9:15")
        #expect(AddFlightViewModel.minutes("9:15") == 555)
        #expect(AddFlightViewModel.minutes("25:00") == nil)
        #expect(AddFlightViewModel.minutes("12") == nil)
    }
}

struct AddingPassTests {
    @Test func aNewPassIsSavedSortedAndOpened() throws {
        let store = InMemoryPassStore(Pass.samples())
        let model = HomeViewModel(store: store)
        var earlier = Pass.samples()[0]
        earlier.id = UUID()
        earlier.flightNumber = "VL100"
        earlier.departure -= 3_600
        try model.add(earlier)
        #expect(model.openIndex == 0)
        #expect(try store.load().passes.count == 6)
    }

    @Test func theSamePassAgainReplacesTheFirst() throws {
        let model = HomeViewModel(store: InMemoryPassStore(Pass.samples()))
        var again = Pass.samples()[0]
        again.id = UUID()
        again.gate = "B12"
        try model.add(again)
        #expect(model.passes.count == 5)
        #expect(model.passes[0].gate == "B12")
    }
}
