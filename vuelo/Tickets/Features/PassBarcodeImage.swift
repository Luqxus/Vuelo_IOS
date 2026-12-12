#if os(iOS)
import CoreImage.CIFilterBuiltins
import SwiftUI

/// The code from the pass, drawn again: black on white in dark mode too.
struct PassBarcodeImage: View {
    let barcode: PassBarcode

    var body: some View {
        if let image = Self.image(for: barcode) {
            Image(decorative: image, scale: 1)
                .interpolation(.none)
                .resizable()
                .scaledToFit()
                .frame(maxHeight: barcode.format == .pdf417 ? 110 : 200)
                .padding()
                .frame(maxWidth: .infinity)
                .background(.white, in: .rect(cornerRadius: 10))
                .accessibilityElement()
                .accessibilityLabel("Boarding pass barcode")
        } else {
            Text("This kind of code can't be drawn here. Use your original boarding pass at the gate.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    /// Nil for Data Matrix, which Core Image cannot generate from text.
    static func image(for barcode: PassBarcode) -> CGImage? {
        guard let message = barcode.text.data(using: .isoLatin1) else { return nil }
        let output: CIImage?
        switch barcode.format {
        case .pdf417:
            let filter = CIFilter.pdf417BarcodeGenerator()
            filter.message = message
            output = filter.outputImage
        case .aztec:
            let filter = CIFilter.aztecCodeGenerator()
            filter.message = message
            output = filter.outputImage
        case .qr:
            let filter = CIFilter.qrCodeGenerator()
            filter.message = message
            output = filter.outputImage
        case .dataMatrix:
            output = nil
        }
        return output.flatMap { CIContext().createCGImage($0, from: $0.extent) }
    }
}
#endif
