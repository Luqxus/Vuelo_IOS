import Foundation
import SwiftData
import Testing
import UIKit
@testable import Vuelo

/// A made-up pass: no real person or booking.
private let raw = "M1DOE/JANEMRS         EABC123 JNBCPTFA 0351 046Y022C0001 100"

private func day(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ min: Int = 0) -> Date {
    Calendar.utc.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
}

struct BcbpTests {
    @Test func readsTheFields() throws {
        let pass = try #require(Bcbp.parse(raw, today: day(2026, 1, 10)))
        #expect(pass.passengerName == "Jane Doe")
        #expect(pass.bookingReference == "ABC123")
        #expect(pass.fromCode == "JNB" && pass.toCode == "CPT")
        #expect(pass.flightNumber == "FA351")
        #expect(pass.airlineName == "FlySafair")
        #expect(pass.seat == "22C")
        #expect(pass.date == day(2026, 2, 15))
        #expect(pass.yearAssumed)
    }

    @Test func aDayLongPastIsNextYear() {
        #expect(Bcbp.parse(raw, today: day(2026, 12, 4))?.date == day(2027, 2, 15))
    }

    @Test func rejectsOtherText() {
        #expect(Bcbp.parse("https://example.com") == nil)
        #expect(Bcbp.parse("") == nil)
    }
}

struct TicketDraftTests {
    private func filled() -> TicketDraft {
        var draft = TicketDraft(pass: Bcbp.parse(raw, today: day(2026, 1, 10))!)
        draft.departs = day(2000, 1, 1, 8, 45)
        draft.arrives = day(2000, 1, 1, 11, 0)
        return draft
    }

    @Test func timesAreRequired() {
        let draft = TicketDraft(pass: Bcbp.parse(raw)!)
        #expect(throws: TicketError.times) { try draft.validated().get() }
    }

    @Test func timesAreReadAtTheAirport() throws {
        let ticket = try filled().validated().get()
        // Johannesburg is two hours ahead of UTC
        #expect(ticket.departure == day(2026, 2, 15, 6, 45))
        #expect(ticket.arrival == day(2026, 2, 15, 9, 0))
        #expect(ticket.fromCity == "Johannesburg")
    }

    @Test func editingKeepsTheDateAndTimes() throws {
        let ticket = try filled().validated().get()
        let again = try TicketDraft(ticket: ticket).validated(id: ticket.id).get()
        #expect(again.departure == ticket.departure && again.arrival == ticket.arrival)
    }

    @Test func anOvernightArrivalIsTheNextDay() {
        let (departure, arrival) = FlightSchedule.resolve(
            date: day(2026, 3, 1), departs: day(2000, 1, 1, 23, 0), arrives: day(2000, 1, 1, 1, 0), from: "JNB", to: "CPT")
        #expect(arrival > departure)
    }

    @MainActor
    @Test func anEditChangesTheStoredTicket() throws {
        let container = try ModelContainer(for: Ticket.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = container.mainContext
        let stored = try filled().validated().get()
        context.insert(stored)
        try context.save()

        var draft = TicketDraft(ticket: stored)
        draft.passengers[0].seat = "1a"
        stored.update(from: try draft.validated(id: stored.id).get())
        try context.save()

        let all = try context.fetch(FetchDescriptor<Ticket>())
        #expect(all.count == 1)
        #expect(all.first?.passengers.first?.seat == "1A")
    }

    @Test func scanningKeepsWhatThePassDoesNotCarry() {
        var draft = filled()
        draft.refundable = true
        draft.passengers.append(PassengerField(name: "Second Person", seat: "22D"))
        let departs = draft.departs

        draft.apply(Bcbp.parse(raw, today: day(2026, 1, 10))!)

        #expect(draft.passengers.map(\.name) == ["Jane Doe", "Second Person"])
        #expect(draft.refundable)
        #expect(draft.departs == departs)
    }

    @Test func aGuessedYearStaysCorrectableAfterSaving() throws {
        var draft = filled()
        draft.barcode = PassBarcode(format: .qr, text: raw).stored
        let again = TicketDraft(ticket: try draft.validated().get())

        #expect(!again.locked.contains(.date))
        #expect(again.locked.isSuperset(of: [.flight, .from, .to, .airline]))
    }

    @Test func aValueThatDiffersFromThePassIsNotLocked() throws {
        var draft = filled()
        draft.barcode = PassBarcode(format: .qr, text: raw).stored
        draft.airline = "Another Name"
        let again = TicketDraft(ticket: try draft.validated().get())

        #expect(!again.locked.contains(.airline))
    }

    @Test func storedBarcodeRoundTrips() {
        let barcode = PassBarcode(format: .qr, text: raw)
        #expect(PassBarcode(stored: barcode.stored) == barcode)
        #expect(PassBarcode(stored: "123456789012") == nil)
    }
}

@MainActor
struct BoardingPassReaderTests {
    /// The app's own drawing of the code, enlarged on white with a quiet zone.
    private func picture(_ format: BarcodeFormat) throws -> UIImage {
        let code = try #require(PassBarcodeImage.image(for: PassBarcode(format: format, text: raw)))
        let size = CGSize(width: code.width * 6, height: code.height * 6)
        let canvas = CGSize(width: size.width + 80, height: size.height + 80)
        let renderer = UIGraphicsImageRenderer(size: canvas)
        return renderer.image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: canvas))
            context.cgContext.interpolationQuality = .none
            UIImage(cgImage: code).draw(in: CGRect(origin: CGPoint(x: 40, y: 40), size: size))
        }
    }

    @Test(arguments: [BarcodeFormat.pdf417, .aztec, .qr])
    func readsAnImage(_ format: BarcodeFormat) async throws {
        let data = try #require(picture(format).pngData())
        guard case let .found(pass, hasMore) = await BoardingPassReader.read(data) else {
            Issue.record("no pass read from \(format)")
            return
        }
        #expect(pass.barcode == PassBarcode(format: format, text: raw))
        #expect(!hasMore)
    }

    @Test func readsAPdf() async throws {
        let image = try picture(.qr)
        let bounds = CGRect(origin: .zero, size: image.size)
        let data = UIGraphicsPDFRenderer(bounds: bounds).pdfData { context in
            context.beginPage()
            image.draw(in: bounds)
        }
        guard case let .found(pass, _) = await BoardingPassReader.read(data) else {
            Issue.record("no pass read from the PDF")
            return
        }
        #expect(pass.flightNumber == "FA351")
    }

    @Test func junkIsUnreadable() async {
        #expect(await BoardingPassReader.read(Data("nonsense".utf8)) == .unreadable)
    }
}
