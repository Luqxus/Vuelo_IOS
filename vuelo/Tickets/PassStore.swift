import Foundation

/// What is kept on the phone: the passes, and what the account's copy still lacks.
nonisolated struct PassArchive: Codable, Equatable {
    /// The account the passes belong to, once known.
    var ownerID: String?
    /// False from a sign in until the account is known again, so nobody sees another person's passes.
    var isConfirmed = true
    var passes: [Pass] = []
    /// Passes not yet uploaded.
    var pending: Set<Pass.ID> = []
    /// Deleted here and not yet in the account. Optional, so files saved before deleting still open.
    var removed: Set<Pass.ID>?
}

/// Where the archive is kept.
protocol PassStore {
    /// Reads the passes kept on the phone.
    ///
    /// - Returns: The passes, or an empty archive if none were saved.
    func load() throws -> PassArchive

    /// Keeps the passes on the phone, in place of what was there.
    ///
    /// - Parameter archive: The passes.
    func save(_ archive: PassArchive) throws
}

/// The archive in a file on this phone, unreadable while it is locked.
struct FilePassStore: PassStore {
    var url = URL.applicationSupportDirectory.appending(path: "passes.json")

    /// Reads the passes from the file.
    ///
    /// - Returns: The passes, or an empty archive if there is no file yet.
    func load() throws -> PassArchive {
        guard FileManager.default.fileExists(atPath: url.path) else { return PassArchive() }
        return try JSONDecoder().decode(PassArchive.self, from: Data(contentsOf: url))
    }

    /// Writes the passes to the file, encrypted while the phone is locked.
    ///
    /// - Parameter archive: The passes.
    func save(_ archive: PassArchive) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        var options: Data.WritingOptions = [.atomic]
        #if os(iOS)
        options.insert(.completeFileProtection)
        #endif
        try JSONEncoder().encode(archive).write(to: url, options: options)
    }
}

/// An archive that lasts only as long as the app, for previews and tests.
final class InMemoryPassStore: PassStore {
    private var archive: PassArchive

    init(_ passes: [Pass] = []) {
        archive = PassArchive(passes: passes)
    }

    /// Gives back what was last saved.
    ///
    /// - Returns: The passes.
    func load() throws -> PassArchive { archive }

    /// Keeps the passes until the app closes.
    ///
    /// - Parameter archive: The passes.
    func save(_ archive: PassArchive) throws { self.archive = archive }
}
