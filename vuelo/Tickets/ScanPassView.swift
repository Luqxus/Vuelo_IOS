import AVFoundation
import SwiftUI
#if os(iOS)
import Vision
import VisionKit
#endif

/// The camera, looking for a boarding pass barcode.
struct ScanPassView: View {
    let found: (String) -> Void
    /// A picture taken with the scan button, to be read like an uploaded one.
    let captured: (Data) -> Void

    @State private var allowed: Bool?
    #if os(iOS)
    @State private var handle = ScannerHandle()
    #endif

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 24).fill(.surface)
                camera
            }
            .clipShape(.rect(cornerRadius: 24))
            scanButton
            Text("Works with paper and on-screen passes")
                .font(.inter(14))
                .foregroundStyle(.textSecondary)
        }
        .padding(24)
        .task { allowed = await AVCaptureDevice.requestAccess(for: .video) }
    }

    /// Takes a picture, for a barcode the live view does not pick up by itself.
    private var scanButton: some View {
        Button(action: capture) {
            Image(.icScan)
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: 28, height: 28)
                .foregroundStyle(.midnightBlack)
                .frame(width: 64, height: 64)
                .background(.sunshine, in: .circle)
                .contentShape(.circle)
                .glassEffect(.clear.interactive(), in: .circle)
        }
        .buttonStyle(.plain)
        .disabled(!hasCamera)
        .opacity(hasCamera ? 1 : 0.4)
        .accessibilityLabel("Scan barcode")
    }

    private var hasCamera: Bool {
        #if os(iOS)
        allowed == true && DataScannerViewController.isSupported
        #else
        false
        #endif
    }

    /// Takes a photo, for a barcode the camera doesn't pick up by itself.
    private func capture() {
        #if os(iOS)
        Task {
            guard let photo = try? await handle.scanner?.capturePhoto(),
                  let data = photo.jpegData(compressionQuality: 0.9) else { return }
            captured(data)
        }
        #endif
    }

    @ViewBuilder private var camera: some View {
        #if os(iOS)
        if allowed == true, DataScannerViewController.isSupported {
            DataScanner(handle: handle, found: found)
            Text("Point at the barcode")
                .font(.inter(16, semibold: true))
                .foregroundStyle(.textPrimary)
                .shadow(radius: 4)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, 40)
        } else if allowed != nil {
            unavailable
        }
        #else
        unavailable
        #endif
    }

    private var unavailable: some View {
        (allowed == false
             ? Text("Vuelo can't use the camera. Allow it in Settings, or upload a file.")
             : Text("No camera to scan with. Go back to upload a file."))
            .font(.inter(15))
            .foregroundStyle(.textSecondary)
            .multilineTextAlignment(.center)
            .padding(32)
    }
}

#if os(iOS)
/// Lets the scan button reach the running camera.
private final class ScannerHandle {
    weak var scanner: DataScannerViewController?
}

private struct DataScanner: UIViewControllerRepresentable {
    let handle: ScannerHandle
    let found: (String) -> Void

    /// Makes the camera screen and starts looking for barcodes.
    ///
    /// - Parameter context: Holds the coordinator that hears what is found.
    /// - Returns: The screen.
    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(
            recognizedDataTypes: [.barcode(symbologies: [.pdf417, .aztec, .qr, .dataMatrix])],
            isHighlightingEnabled: true
        )
        scanner.delegate = context.coordinator
        try? scanner.startScanning()
        handle.scanner = scanner
        return scanner
    }

    /// Does nothing: the camera screen never changes.
    ///
    /// - Parameters:
    ///   - scanner: Not used.
    ///   - context: Not used.
    func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {}

    /// Stops the camera when the screen goes away.
    ///
    /// - Parameters:
    ///   - scanner: The camera screen.
    ///   - coordinator: Not used.
    static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: Coordinator) {
        scanner.stopScanning()
    }

    /// Makes the object that hears what the camera finds.
    ///
    /// - Returns: The coordinator.
    func makeCoordinator() -> Coordinator { Coordinator(found: found) }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        private let found: (String) -> Void
        private var isDone = false

        init(found: @escaping (String) -> Void) {
            self.found = found
        }

        /// Passes on the first barcode found, and stops looking.
        ///
        /// - Parameters:
        ///   - dataScanner: The camera screen.
        ///   - addedItems: What it has just found.
        ///   - allItems: Not used.
        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem],
                         allItems: [RecognizedItem]) {
            for case .barcode(let barcode) in addedItems where !isDone {
                guard let text = barcode.payloadStringValue else { continue }
                isDone = true
                dataScanner.stopScanning()
                found(text)
            }
        }
    }
}
#endif
