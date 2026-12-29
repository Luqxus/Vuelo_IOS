import Foundation

/// A real boarding pass, for where a made-up one won't do.
enum BoardingPassFixture {
    /// A scanned Delta pass, Atlanta to Memphis. Only found once the picture is enlarged in the Simulator.
    static let delta = path("delta-boarding-pass.png")

    private static func path(_ name: String) -> String {
        URL(filePath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "Fixtures/\(name)").path
    }
}
