import CoreImage.CIFilterBuiltins
import SwiftUI

/// The pass's barcode redrawn as PDF417, one of the symbologies airlines print.
struct PassBarcodeImage: View {
    let message: String

    var body: some View {
        if let image = Self.image(for: message) {
            Image(decorative: image, scale: 1)
                .interpolation(.none)
                .resizable()
                .scaledToFit()
        }
    }

    private static let context = CIContext()

    /// Draws a message as a PDF417 barcode, the kind on boarding passes.
    ///
    /// - Parameter message: What the barcode says.
    /// - Returns: The picture, or nil if the message is empty or can't be drawn.
    static func image(for message: String) -> CGImage? {
        guard !message.isEmpty, let data = message.data(using: .isoLatin1) else { return nil }
        let filter = CIFilter.pdf417BarcodeGenerator()
        filter.message = data
        guard let output = filter.outputImage else { return nil }
        return context.createCGImage(output, from: output.extent)
    }
}
