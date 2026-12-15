import CoreGraphics
import Foundation
import ImageIO
import Vision

/// Finds the barcodes in a picture or a PDF, on this device.
protocol BarcodeReader {
    func barcodes(in file: Data) async -> [String]
    /// The times printed on the pass in the picture, when it has them.
    func printedTimes(in file: Data) async -> PrintedTimes
}

extension BarcodeReader {
    func printedTimes(in file: Data) async -> PrintedTimes { PrintedTimes() }
}

struct VisionBarcodeReader: BarcodeReader {
    func barcodes(in file: Data) async -> [String] {
        await Task.detached(priority: .userInitiated) { Self.read(file) }.value
    }

    private nonisolated static func read(_ file: Data) -> [String] {
        for page in pages(of: file) {
            let found = detect(in: page)
            if !found.isEmpty { return found }
            // Fine barcodes in small pictures are often only found once enlarged.
            if let larger = enlarged(page) {
                let found = detect(in: larger)
                if !found.isEmpty { return found }
            }
        }
        return []
    }

    func printedTimes(in file: Data) async -> PrintedTimes {
        await Task.detached(priority: .userInitiated) { Self.readTimes(file) }.value
    }

    private nonisolated static func readTimes(_ file: Data) -> PrintedTimes {
        for page in pages(of: file) {
            let found = PrintedTimes.find(in: words(in: page))
            if !found.isEmpty { return found }
            // Small print in small pictures is often only read once enlarged.
            if let larger = enlarged(page) {
                let found = PrintedTimes.find(in: words(in: larger))
                if !found.isEmpty { return found }
            }
        }
        return PrintedTimes()
    }

    private nonisolated static func words(in image: CGImage) -> [TextBox] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        // Codes and names would be "corrected" into words.
        request.usesLanguageCorrection = false
        #if targetEnvironment(simulator)
        request.revision = VNRecognizeTextRequestRevision1
        #endif
        do {
            try VNImageRequestHandler(cgImage: image).perform([request])
        } catch {
            print("Text reading failed: \(error)")
        }
        return (request.results ?? []).compactMap { line in
            line.topCandidates(1).first.map { TextBox(text: $0.string, box: line.boundingBox) }
        }
    }

    private nonisolated static func detect(in image: CGImage) -> [String] {
        let request = VNDetectBarcodesRequest()
        #if targetEnvironment(simulator)
        // The current detector needs hardware the Simulator lacks; the first one doesn't.
        request.revision = VNDetectBarcodesRequestRevision1
        #endif
        request.symbologies = [.pdf417, .aztec, .qr, .dataMatrix]
        do {
            try VNImageRequestHandler(cgImage: image).perform([request])
        } catch {
            print("Barcode reading failed: \(error)")
        }
        return request.results?.compactMap(\.payloadStringValue) ?? []
    }

    /// Twice the size with a white border, which barcodes near an edge need. Nil when the picture is
    /// already large.
    private nonisolated static func enlarged(_ image: CGImage) -> CGImage? {
        let margin = 40
        let (width, height) = (image.width * 2 + margin * 2, image.height * 2 + margin * 2)
        guard max(width, height) <= 6000, let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { return nil }
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: margin, y: margin, width: image.width * 2, height: image.height * 2))
        return context.makeImage()
    }

    /// A picture is one page; the first few pages of a PDF are drawn as pictures.
    private nonisolated static func pages(of file: Data) -> [CGImage] {
        if let provider = CGDataProvider(data: file as CFData), let document = CGPDFDocument(provider),
           document.numberOfPages > 0 {
            return (1...min(document.numberOfPages, 4)).compactMap { document.page(at: $0).flatMap(draw) }
        }
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 3000,
        ] as CFDictionary
        guard let source = CGImageSourceCreateWithData(file as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options) else { return [] }
        return [image]
    }

    private nonisolated static func draw(_ page: CGPDFPage) -> CGImage? {
        let box = page.getBoxRect(.cropBox)
        let scale = min(4, 3000 / max(box.width, box.height))
        let size = CGSize(width: box.width * scale, height: box.height * scale)
        guard let context = CGContext(
            data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { return nil }
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(CGRect(origin: .zero, size: size))
        context.scaleBy(x: scale, y: scale)
        context.translateBy(x: -box.minX, y: -box.minY)
        context.drawPDFPage(page)
        return context.makeImage()
    }
}
