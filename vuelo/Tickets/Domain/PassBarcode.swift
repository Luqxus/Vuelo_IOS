/// The kinds of 2D code a boarding pass carries. Raw values match the Android app.
nonisolated enum BarcodeFormat: String, CaseIterable, Sendable {
    case pdf417 = "PDF417", aztec = "AZTEC", qr = "QR_CODE", dataMatrix = "DATA_MATRIX"
}

nonisolated struct PassBarcode: Equatable, Sendable {
    var format: BarcodeFormat
    var text: String

    /// "PDF417:M1DOE/JANE..."
    var stored: String { "\(format.rawValue):\(text)" }

    init(format: BarcodeFormat, text: String) {
        self.format = format
        self.text = text
    }

    init?(stored: String) {
        guard let format = BarcodeFormat.allCases.first(where: { stored.hasPrefix($0.rawValue + ":") }) else { return nil }
        let text = String(stored.dropFirst(format.rawValue.count + 1))
        if text.isEmpty { return nil }
        self.init(format: format, text: text)
    }
}
