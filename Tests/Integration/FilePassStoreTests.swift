import Foundation
import Testing
@testable import vuelo

struct FilePassStoreTests {
    @Test func savedPassesComeBack() throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = FilePassStore(url: folder.appending(path: "passes.json"))
        #expect(try store.load() == PassArchive())

        let passes = Pass.samples()
        let archive = PassArchive(ownerID: "one", passes: passes, pending: [passes[0].id])
        try store.save(archive)
        #expect(try store.load() == archive)
    }
}
