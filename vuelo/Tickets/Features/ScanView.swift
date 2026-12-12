#if os(iOS)
import AVFoundation
import SwiftUI
import Vision
import VisionKit

@MainActor
enum PassScanner {
    /// False in the Simulator and on devices without a suitable camera.
    static var isSupported: Bool { DataScannerViewController.isSupported }
}

struct ScanView: View {
    @Environment(\.dismiss) private var dismiss
    let onPass: (BoardingPass) -> Void
    /// Nil until the person has answered the camera question, so the view redraws once they do.
    @State private var access: Bool?

    var body: some View {
        NavigationStack {
            Group {
                if access == nil {
                    ProgressView()
                } else if access == true, DataScannerViewController.isAvailable {
                    Scanner(onPass: onPass).ignoresSafeArea()
                } else {
                    ContentUnavailableView("Camera not available", systemImage: "camera",
                                           description: Text("Allow camera access for Vuelo in Settings."))
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
        .task { access = await AVCaptureDevice.requestAccess(for: .video) }
    }
}

private struct Scanner: UIViewControllerRepresentable {
    let onPass: (BoardingPass) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onPass: onPass) }

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(
            recognizedDataTypes: [.barcode(symbologies: [.pdf417, .aztec, .qr, .dataMatrix])],
            isHighlightingEnabled: true
        )
        scanner.delegate = context.coordinator
        return scanner
    }

    func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {
        try? scanner.startScanning()
    }

    static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: Coordinator) {
        scanner.stopScanning()
    }

    @MainActor
    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        private let onPass: (BoardingPass) -> Void
        private var done = false

        init(onPass: @escaping (BoardingPass) -> Void) { self.onPass = onPass }

        func dataScanner(_ scanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            for case let .barcode(code) in addedItems where !done {
                if let pass = BoardingPassReader.pass(symbology: code.observation.symbology, text: code.payloadStringValue) {
                    done = true
                    onPass(pass)
                }
            }
        }
    }
}

#Preview("Scan", traits: .vuelo) {
    ScanView { _ in }
}
#endif
