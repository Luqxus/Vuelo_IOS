import Foundation

/// Real boarding passes, for where a made-up one won't do.
enum BoardingPassFixture {
    /// A scanned Delta pass, Atlanta to Memphis. Only found once the picture is enlarged in the Simulator.
    static let delta = path("delta-boarding-pass.png")
    /// An old FlySafair pass, Johannesburg (Lanseria) to Cape Town. Personal, so it is not in the repository.
    static let flySafair = path("flysafair-boarding-pass.png")
    static let hasFlySafair = FileManager.default.fileExists(atPath: flySafair)

    private static func path(_ name: String) -> String {
        URL(filePath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "Fixtures/\(name)").path
    }
}
