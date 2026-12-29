import Foundation
import Testing
@testable import vuelo

/// Real Vision, reading a barcode drawn the way the app draws it.
struct BarcodeReaderTests {
    private let message = Pass.samples()[0].barcode

    @Test func readsTheBarcodeInAPicture() async throws {
        #expect(await VisionBarcodeReader().barcodes(in: SamplePicture.png(barcode: message)) == [message])
    }

    @Test func readsAScannedBoardingPass() async throws {
        let scan = try Data(contentsOf: URL(filePath: BoardingPassFixture.delta))
        let codes = await VisionBarcodeReader().barcodes(in: scan)
        let pass = try #require(codes.lazy.compactMap(Bcbp.init).first)
        #expect(pass.passenger == "Josuhua Solle")
        #expect(pass.bookingReference == "QHSLJX")
        #expect((pass.fromCode, pass.toCode) == ("ATL", "MEM"))
        #expect(pass.flightNumber == "DL254")
        #expect(pass.seat == "28C")
        #expect(pass.seatClass == SeatClass.economy)
        #expect(pass.dayOfYear == 6)
    }

    @Test(.enabled(if: BoardingPassFixture.hasFlySafair, "The pass is not in the repository"))
    func readsAFlySafairPass() async throws {
        let scan = try Data(contentsOf: URL(filePath: BoardingPassFixture.flySafair))
        let codes = await VisionBarcodeReader().barcodes(in: scan)
        let pass = try #require(codes.lazy.compactMap(Bcbp.init).first)
        #expect(pass.passenger == "Lucas Lebelwane")
        #expect((pass.fromCode, pass.toCode) == ("HLA", "CPT"))
        #expect(pass.flightNumber == "FA351")
        #expect(pass.seat == "22C")
        #expect(pass.seatClass == SeatClass.economy)
        #expect(pass.dayOfYear == 46)
    }

    @Test func aBlankPageHasNoBarcodes() async {
        #expect(await VisionBarcodeReader().barcodes(in: SamplePicture.png(barcode: "")).isEmpty)
    }

    @Test func rubbishHasNoBarcodes() async {
        #expect(await VisionBarcodeReader().barcodes(in: Data("not a picture".utf8)).isEmpty)
    }
}
