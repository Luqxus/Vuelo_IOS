#if DEBUG
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Pictures to upload in tests, where there is no photo library or camera to use.
enum SamplePicture {
    /// A white page with `message` as a barcode, or a blank page when it is empty. PNG.
    ///
    /// - Parameter message: What the barcode says.
    /// - Returns: The picture's data.
    static func png(barcode message: String) -> Data {
        let barcode = PassBarcodeImage.image(for: message)
        let scale = 4, margin = 40
        let width = (barcode?.width ?? 50) * scale + margin * 2
        let height = (barcode?.height ?? 50) * scale + margin * 2
        let data = NSMutableData()
        guard let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { return data as Data }
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.interpolationQuality = .none
        if let barcode {
            context.draw(barcode, in: CGRect(x: margin, y: margin, width: barcode.width * scale, height: barcode.height * scale))
        }
        guard let image = context.makeImage(),
              let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil)
        else { return data as Data }
        CGImageDestinationAddImage(destination, image, nil)
        CGImageDestinationFinalize(destination)
        return data as Data
    }
}
#endif
