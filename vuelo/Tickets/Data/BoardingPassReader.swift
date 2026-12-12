import CoreGraphics
import Foundation
import ImageIO
import Vision

nonisolated enum PassReading: Equatable, Sendable {
    case found(BoardingPass, hasMore: Bool)
    case noBarcode
    case unreadable
}

/// Finds the barcode with Vision on the device: the file is never sent anywhere.
nonisolated enum BoardingPassReader {
    private static let maxPages = 10
    private static let pagePixels: CGFloat = 2400

    static func read(_ data: Data) async -> PassReading {
        await Task.detached(priority: .userInitiated) { readNow(data) }.value
    }

    private static func readNow(_ data: Data) -> PassReading {
        do {
            let passes: [BoardingPass]
            if data.starts(with: Data("%PDF-".utf8)) {
                guard let provider = CGDataProvider(data: data as CFData),
                      let pdf = CGPDFDocument(provider), pdf.isUnlocked else { return .unreadable }
                passes = try stride(from: 1, through: min(pdf.numberOfPages, maxPages), by: 1).flatMap { number in
                    guard let page = pdf.page(at: number), let image = render(page) else { return [BoardingPass]() }
                    return try detect(image)
                }
            } else {
                guard let source = CGImageSourceCreateWithData(data as CFData, nil),
                      let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return .unreadable }
                passes = try detect(image)
            }
            var seen = Set<String>()
            let different = passes.filter { seen.insert($0.barcode?.text ?? "").inserted }
            guard let first = different.first else { return .noBarcode }
            return .found(first, hasMore: different.count > 1)
        } catch {
            return .unreadable
        }
    }

    private static func detect(_ image: CGImage) throws -> [BoardingPass] {
        let request = VNDetectBarcodesRequest()
#if targetEnvironment(simulator)
        // The current detector cannot start in the Simulator ("Could not create inference context")
        request.revision = VNDetectBarcodesRequestRevision1
#endif
        request.symbologies = [.pdf417, .aztec, .qr, .dataMatrix]
        try VNImageRequestHandler(cgImage: image).perform([request])
        return (request.results ?? []).compactMap { pass(symbology: $0.symbology, text: $0.payloadStringValue) }
    }

    static func pass(symbology: VNBarcodeSymbology, text: String?) -> BoardingPass? {
        guard let text, var pass = Bcbp.parse(text) else { return nil }
        let format: BarcodeFormat
        switch symbology {
        case .pdf417: format = .pdf417
        case .aztec: format = .aztec
        case .qr: format = .qr
        case .dataMatrix: format = .dataMatrix
        default: return nil
        }
        pass.barcode = PassBarcode(format: format, text: text)
        return pass
    }

    /// The page on white (a PDF page is transparent), large enough for the barcode's fine bars.
    private static func render(_ page: CGPDFPage) -> CGImage? {
        let box = page.getBoxRect(.cropBox)
        let turned = page.rotationAngle % 180 != 0
        let size = turned ? CGSize(width: box.height, height: box.width) : box.size
        guard size.width > 0, size.height > 0 else { return nil }
        let scale = pagePixels / max(size.width, size.height)
        guard let context = CGContext(
            data: nil, width: max(Int(size.width * scale), 1), height: max(Int(size.height * scale), 1),
            bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { return nil }
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: context.width, height: context.height))
        context.scaleBy(x: scale, y: scale)
        context.concatenate(page.getDrawingTransform(.cropBox, rect: CGRect(origin: .zero, size: size), rotate: 0, preserveAspectRatio: true))
        context.drawPDFPage(page)
        return context.makeImage()
    }
}
