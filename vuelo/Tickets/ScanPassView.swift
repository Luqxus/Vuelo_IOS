import AVFoundation
import SwiftUI
#if os(iOS)
import Vision
import VisionKit
#endif

/// The camera, looking for a boarding pass barcode.
struct ScanPassView: View {
    let found: (String) -> Void
    let upload: () -> Void

    @State private var allowed: Bool?

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 24).fill(.charcoal)
                camera
            }
            .clipShape(.rect(cornerRadius: 24))
            Button("Upload a file instead", action: upload).buttonStyle(FlightButtonStyle())
            Text("Works with paper and on-screen passes")
                .font(.inter(14))
                .foregroundStyle(.silverMist)
        }
        .padding(24)
        .task { allowed = await AVCaptureDevice.requestAccess(for: .video) }
    }

    @ViewBuilder private var camera: some View {
        #if os(iOS)
        if allowed == true, DataScannerViewController.isSupported {
            DataScanner(found: found)
            Text("Point at the barcode")
                .font(.inter(16, semibold: true))
                .foregroundStyle(.pureWhite)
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
             : Text("No camera to scan with. Upload a file instead."))
            .font(.inter(15))
            .foregroundStyle(.silverMist)
            .multilineTextAlignment(.center)
            .padding(32)
    }
}

#if os(iOS)
private struct DataScanner: UIViewControllerRepresentable {
    let found: (String) -> Void

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(
            recognizedDataTypes: [.barcode(symbologies: [.pdf417, .aztec, .qr, .dataMatrix])],
            isHighlightingEnabled: true
        )
        scanner.delegate = context.coordinator
        try? scanner.startScanning()
        return scanner
    }

    func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {}

    static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: Coordinator) {
        scanner.stopScanning()
    }

    func makeCoordinator() -> Coordinator { Coordinator(found: found) }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        private let found: (String) -> Void
        private var isDone = false

        init(found: @escaping (String) -> Void) {
            self.found = found
        }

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
