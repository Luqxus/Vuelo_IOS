import Testing
import UIKit
@testable import vuelo

/// A made-up pass: no real person or booking.
private let raw = "M1DOE/JANEMRS         EABC123 JNBCPTFA 0351 046Y022C0001 100"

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
