import Foundation
import Testing
@testable import vuelo

struct AppwriteConfigTests {
    private func load(_ text: String) throws -> [String: String] {
        let file = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: file) }
        try Data(text.utf8).write(to: file)
        return AppwriteConfig.load(file)
    }

    @Test func readsTheIDs() throws {
        #expect(try load(#"{"endpoint": "https://example.com/v1", "projectID": "abc"}"#)
            == ["endpoint": "https://example.com/v1", "projectID": "abc"])
    }

    @Test func aMissingOrBrokenFileHasNone() throws {
        #expect(AppwriteConfig.load(nil).isEmpty)
        #expect(AppwriteConfig.load(URL(filePath: "/nowhere.json")).isEmpty)
        #expect(try load("not json").isEmpty)
    }
}
