import Foundation
import Testing
@testable import vuelo

/// An account's rows, held in memory.
private final class FakeRemote: PassRemote {
    var owner = "ada"
    var isOffline = false
    var rows: [String: [Pass.ID: Pass]] = [:]

    func accountID() async throws -> String {
        if isOffline { throw URLError(.notConnectedToInternet) }
        return owner
    }

    func save(_ pass: Pass, ownerID: String) async throws { rows[ownerID, default: [:]][pass.id] = pass }
    func passes() async throws -> [Pass] { Array(rows[owner, default: [:]].values) }
    func delete(_ id: Pass.ID) async throws {
        if isOffline { throw URLError(.notConnectedToInternet) }
        rows[owner]?[id] = nil
    }
}

struct PassLibraryTests {
    private let pass = Pass.samples()[0]
    private let other = Pass.samples()[1]

    @Test func aNewPassIsUploaded() async throws {
        let remote = FakeRemote()
        let library = PassLibrary(store: InMemoryPassStore(), remote: remote)
        try library.add(pass)
        #expect(!library.isBackedUp)
        await library.sync()
        #expect(remote.rows["ada"]?[pass.id] == pass)
        #expect(library.isBackedUp)
    }

    @Test func aDeletedPassLeavesTheAccountAndStaysGone() async throws {
        let remote = FakeRemote()
        let store = InMemoryPassStore()
        let library = PassLibrary(store: store, remote: remote)
        try library.add(pass)
        await library.sync()

        remote.isOffline = true
        try library.remove(pass.id)
        await library.sync()
        #expect(library.passes.isEmpty && remote.rows["ada"]?.count == 1)

        remote.isOffline = false
        // A later launch.
        let later = PassLibrary(store: store, remote: remote)
        await later.sync()
        #expect(later.passes.isEmpty && remote.rows["ada"]?.isEmpty == true)
    }

    @Test func offlineItWaitsAndIsUploadedLater() async throws {
        let remote = FakeRemote()
        remote.isOffline = true
        let store = InMemoryPassStore()
        let library = PassLibrary(store: store, remote: remote)
        try library.add(pass)
        await library.sync()
        #expect(library.syncFailed && library.hasPending)
        #expect(library.passes == [pass])

        remote.isOffline = false
        // A later launch.
        let later = PassLibrary(store: store, remote: remote)
        await later.sync()
        #expect(remote.rows["ada"]?.count == 1)
        #expect(!later.hasPending)
    }

    @Test func passesAddedElsewhereAreFetched() async {
        let remote = FakeRemote()
        remote.rows["ada"] = [other.id: other]
        let library = PassLibrary(store: InMemoryPassStore([pass]), remote: remote)
        await library.sync()
        #expect(library.passes == [pass, other])
    }

    @Test func anotherAccountNeverSeesOrReceivesThem() async throws {
        let remote = FakeRemote()
        let library = PassLibrary(store: InMemoryPassStore(), remote: remote)
        await library.sync()
        remote.isOffline = true
        try library.add(pass)

        remote.isOffline = false
        remote.owner = "grace"
        library.accountMayHaveChanged()
        #expect(library.passes.isEmpty)
        await library.sync()
        #expect(library.passes.isEmpty)
        #expect(remote.rows["grace"] == nil)
    }

    @Test func signingInAgainAsTheSamePersonKeepsThem() async throws {
        let remote = FakeRemote()
        let library = PassLibrary(store: InMemoryPassStore(), remote: remote)
        try library.add(pass)
        await library.sync()
        library.accountMayHaveChanged()
        await library.sync()
        #expect(library.passes == [pass])
    }
}

struct PassRowTests {
    @Test func aPassSurvivesTheTripToARow() throws {
        var pass = Pass.samples()[0]
        pass.terminal = nil
        let json = try JSONSerialization.data(withJSONObject: PassRow.data(for: pass))
        let row = try JSONDecoder().decode(PassRow.self, from: json)
        #expect(row.pass(id: pass.id.uuidString.lowercased()) == pass)
    }

    @Test func datesAsTheServerWritesThemAreRead() throws {
        let data = PassRow.data(for: Pass.samples()[0]).merging(["departure": "2026-12-13T10:15:00.000+00:00"]) { $1 }
        let row = try JSONDecoder().decode(PassRow.self, from: JSONSerialization.data(withJSONObject: data))
        let pass = try #require(row.pass(id: UUID().uuidString))
        #expect(PassFormat.time(pass.departure) == "10:15")
    }

    @Test func longTextIsCutToTheColumnsSize() {
        var pass = Pass.samples()[0]
        pass.gate = String(repeating: "9", count: 40)
        #expect((PassRow.data(for: pass)["gate"] as? String)?.count == 8)
    }
}
