import CoreGraphics
import Foundation
import Testing
@testable import vuelo

private final class OneAnswer: FlightStatusSource {
    var status: FlightStatus?
    init(_ status: FlightStatus?) { self.status = status }
    func status(flight: String, from: String, to: String, date: String) async throws -> FlightStatus? { status }
}

struct LiveDetailsTests {
    private let english = Locale(identifier: "en_GB")
    private let pass = Pass.samples(from: Date(timeIntervalSince1970: 1_797_206_400))[0]

    private func status(gate: String? = "C9", terminal: String? = "3", delay: Int? = 1_500) -> FlightStatus {
        var status = SampleFlightStatusSource.enroute
        status.gate = gate
        status.terminal = terminal
        status.departureDelay = delay
        return status
    }

    @Test func aDelayMovesBoarding() throws {
        let live = LiveDetails(status())
        #expect(live.isDelayed)
        #expect(live.boarding(of: pass) == pass.boarding?.addingTimeInterval(1_500))
    }

    @Test func aSmallOrNegativeDelayMovesNothing() {
        for delay in [nil, -600, 120] as [Int?] {
            let live = LiveDetails(status(delay: delay))
            #expect(live.boarding(of: pass) == pass.boarding)
        }
    }

    @Test func aLookUpRecordsTheDetailsAndTheyAreKept() async throws {
        let suite = "vuelo.tests.live." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let tracker = FlightTracker(source: OneAnswer(status()), live: LiveDetailsStore(defaults: defaults),
                                    now: { pass.departure })
        _ = await tracker.tracking(of: pass)
        #expect(tracker.live.details[pass.id]?.delay == 1_500)
        // A new launch finds them again.
        #expect(LiveDetailsStore(defaults: defaults).details[pass.id] == LiveDetails(status()))
    }

    @Test func passesThatAreGoneAreForgotten() {
        let store = LiveDetailsStore()
        let other = Pass.samples()[1]
        store.record(status(), for: pass)
        store.record(status(), for: other)
        store.forget(except: [other.id])
        #expect(store.details.keys.contains(pass.id) == false)
        #expect(store.details.keys.contains(other.id))
    }

    @Test func theReminderFollowsTheDelay() throws {
        let gmt = try #require(TimeZone(identifier: "GMT"))
        let live = LiveDetails(status())
        var pass = pass
        pass.gate = "B47"
        let reminder = BoardingReminders.reminder(for: pass, in: gmt, locale: english, live: live)
        let boarding = try #require(pass.boarding)
        #expect(reminder.at == boarding.addingTimeInterval(1_500 - 3_600))
        #expect(reminder.body.contains(PassFormat.time(boarding.addingTimeInterval(1_500))))
        #expect(reminder.body.hasSuffix("Gate B47."))
    }
}

struct SavedGateTests {
    private func library(_ pass: Pass) throws -> PassLibrary {
        let library = PassLibrary(store: InMemoryPassStore())
        try library.add(pass)
        return library
    }

    private func status(gate: String?, terminal: String?) -> FlightStatus {
        var status = SampleFlightStatusSource.enroute
        status.gate = gate
        status.terminal = terminal
        return status
    }

    @Test func aNewGateAndTerminalAreSavedWithThePass() throws {
        var pass = Pass.samples()[0]
        pass.gate = "B47"
        pass.terminal = nil
        let library = try library(pass)
        #expect(library.apply(status(gate: "C9", terminal: "3"), to: pass.id))
        let saved = try #require(library.passes.first { $0.id == pass.id })
        #expect(saved.gate == "C9" && saved.terminal == "3")
        #expect(library.hasPending)
    }

    @Test func nothingIsSavedWhenNothingChanged() throws {
        var pass = Pass.samples()[0]
        pass.gate = "C9"
        let library = try library(pass)
        #expect(!library.apply(status(gate: "C9", terminal: nil), to: pass.id))
    }

    @Test func aBlankNeverReplacesAGate() throws {
        var pass = Pass.samples()[0]
        pass.gate = "B47"
        let library = try library(pass)
        #expect(!library.apply(status(gate: "", terminal: ""), to: pass.id))
        #expect(library.passes.first { $0.id == pass.id }?.gate == "B47")
    }

    @Test func aChangedGateIsStillTheSameFlightToTheTracker() async throws {
        var pass = Pass.samples()[0]
        let source = OneAnswer(status(gate: "C9", terminal: "3"))
        var heard: [String] = []
        let tracker = FlightTracker(source: source, didHear: { _, status in heard.append(status.gate ?? "") },
                                    now: { pass.departure })
        _ = await tracker.tracking(of: pass)
        pass.gate = "C9"
        source.status = nil
        // Answered from memory, so the source is not asked again.
        #expect(await tracker.tracking(of: pass) != .notFound)
        #expect(heard == ["C9"])
    }
}

struct SavedTimesTests {
    private let pass = Pass.samples(from: Date(timeIntervalSince1970: 1_797_206_400))[0]

    private func library() throws -> PassLibrary {
        let library = PassLibrary(store: InMemoryPassStore())
        try library.add(pass)
        return library
    }

    private func status(departs: Date?, arrives: Date?, state: FlightStatus.State = .scheduled) -> FlightStatus {
        var status = SampleFlightStatusSource.enroute
        status.state = state
        status.gate = nil
        status.terminal = nil
        status.departs = departs
        status.arrives = arrives
        return status
    }

    @Test func theAirlinesTimesReplaceThePrintedOnes() throws {
        let library = try library()
        let departs = pass.departure.addingTimeInterval(1_500)
        let arrives = try #require(pass.arrival).addingTimeInterval(1_200)
        #expect(library.apply(status(departs: departs, arrives: arrives), to: pass.id))
        let saved = try #require(library.passes.first)
        #expect(saved.departure == departs && saved.arrival == arrives)
        #expect(library.hasPending)
    }

    @Test func timesThatHaveNotChangedSaveNothing() throws {
        let library = try library()
        #expect(!library.apply(status(departs: pass.departure, arrives: pass.arrival), to: pass.id))
    }

    @Test func aCancelledFlightKeepsItsTimes() throws {
        let library = try library()
        let later = pass.departure.addingTimeInterval(3_600)
        #expect(!library.apply(status(departs: later, arrives: later.addingTimeInterval(3_600), state: .cancelled),
                               to: pass.id))
    }

    @Test func aFlightPushedToAnotherDayKeepsItsTimes() throws {
        let library = try library()
        let tomorrow = pass.departure.addingTimeInterval(86_400)
        #expect(!library.apply(status(departs: tomorrow, arrives: tomorrow.addingTimeInterval(3_600)), to: pass.id))
    }

    @Test func anArrivalBeforeTheDepartureIsNotBelieved() throws {
        let library = try library()
        let departs = pass.departure.addingTimeInterval(600)
        #expect(!library.apply(status(departs: departs, arrives: departs.addingTimeInterval(-60)), to: pass.id))
    }
}

struct PrintedTimesTests {
    private func box(_ text: String, _ x: Double, _ y: Double, width: Double = 0.1) -> TextBox {
        TextBox(text: text, box: CGRect(x: x, y: y, width: width, height: 0.05))
    }

    @Test func aTimeBelowItsLabelIsRead() {
        let boxes = [box("DEPARTS", 0.45, 0.62), box("451P", 0.46, 0.57)]
        #expect(PrintedTimes.find(in: boxes) == PrintedTimes(departs: 16 * 60 + 51, arrives: nil))
    }

    @Test func aTimeOnTheSameLineIsRead() {
        #expect(PrintedTimes.find(in: [box("Departure 08:45", 0.1, 0.5, width: 0.3), box("Arrival 11:00", 0.6, 0.5, width: 0.3)])
                == PrintedTimes(departs: 525, arrives: 660))
    }

    @Test func theGateIsNotADeparture() {
        #expect(PrintedTimes.find(in: [box("DEPARTURE GATE B26", 0.1, 0.3, width: 0.4), box("08:15", 0.1, 0.25)]).isEmpty)
    }

    @Test func aTimeNothingLabelsIsIgnored() {
        #expect(PrintedTimes.find(in: [box("FLIGHT", 0.1, 0.5), box("16:51", 0.1, 0.45)]).isEmpty)
    }

    private static let formats: [(String, Int)] = [
        ("451P", 1_011), ("1205A", 5), ("12:30 PM", 750), ("9.05", 545), ("16:51", 1_011), ("4:51 pm", 1_011),
    ]

    @Test(arguments: formats)
    func timesAreReadInTheirOwnFormat(text: String, minutes: Int) {
        #expect(PrintedTimes.time(in: text) == minutes)
    }

    @Test(arguments: ["25:00", "13:75", "0P", "NW9030", "06JAN"])
    func nonsenseIsNotATime(text: String) {
        #expect(PrintedTimes.time(in: text) == nil)
    }

    @Test func readTimesFillTheFields() {
        let model = AddFlightViewModel(reader: FakeReaderWithTimes(), onSave: { _ in })
        let code = Pass.samples()[0].barcode
        model.read(codes: [code], times: PrintedTimes(departs: 525, arrives: 660))
        #expect(model.departs == "08:45" && model.arrives == "11:00" && model.timesWereRead)
        model.read(codes: [code])
        #expect(model.departs.isEmpty && !model.timesWereRead)
    }
}

private struct FakeReaderWithTimes: BarcodeReader {
    func barcodes(in file: Data) async -> [String] { [] }
}
