import Foundation
import Observation

/// The account's copy of the passes.
protocol PassRemote {
    /// Finds out who is signed in.
    ///
    /// - Returns: The account's ID.
    func accountID() async throws -> String

    /// Creates the pass, or replaces the one with the same ID.
    ///
    /// - Parameters:
    ///   - pass: The pass.
    ///   - ownerID: The account it belongs to.
    func save(_ pass: Pass, ownerID: String) async throws

    /// Fetches every pass in the account.
    ///
    /// - Returns: The passes.
    func passes() async throws -> [Pass]

    /// Succeeds when the account no longer has it, whether or not it ever did.
    ///
    /// - Parameter id: The pass's ID.
    func delete(_ id: Pass.ID) async throws
}

/// The user's passes. They are saved on the phone first, and copied to the account when it can be reached.
///
/// A pass deleted on another phone stays on this one: syncing only takes away what was deleted here.
@Observable
final class PassLibrary {
    private var archive = PassArchive()
    private(set) var loadFailed = false
    /// True when the last try to reach the account failed.
    private(set) var syncFailed = false

    @ObservationIgnored private let store: any PassStore
    @ObservationIgnored private let remote: (any PassRemote)?
    @ObservationIgnored private var isSyncing = false
    @ObservationIgnored private var needsAnotherSync = false

    init(store: any PassStore, remote: (any PassRemote)? = nil) {
        self.store = store
        self.remote = remote
        do {
            archive = try store.load()
        } catch {
            loadFailed = true
        }
    }

    /// In departure order.
    var passes: [Pass] {
        archive.isConfirmed ? archive.passes.sorted { $0.departure < $1.departure } : []
    }

    /// True when every pass is in the account.
    var isBackedUp: Bool { remote != nil && archive.isConfirmed && archive.pending.isEmpty && !syncFailed }
    var hasPending: Bool { !archive.pending.isEmpty }

    /// Saves a pass. The same passenger on the same flight replaces what was there.
    ///
    /// - Parameter pass: The new pass.
    /// - Returns: The saved pass's ID.
    @discardableResult
    func add(_ pass: Pass) throws -> Pass.ID {
        // Never overwrite a file that couldn't be read.
        guard !loadFailed else { throw CocoaError(.fileReadCorruptFile) }
        var updated = archive
        var pass = pass
        // Added by whoever is signed in now, so the old account's passes must not stay with it.
        if !updated.isConfirmed {
            updated = PassArchive()
        }
        if let index = updated.passes.firstIndex(where: {
            $0.flightNumber == pass.flightNumber && $0.passenger == pass.passenger
                && abs($0.departure.timeIntervalSince(pass.departure)) < 86_400
        }) {
            pass.id = updated.passes[index].id
            updated.passes[index] = pass
        } else {
            updated.passes.append(pass)
        }
        updated.pending.insert(pass.id)
        try store.save(updated)
        archive = updated
        return pass.id
    }

    /// Takes the pass off the phone now, and out of the account when it can be reached.
    ///
    /// - Parameter id: The pass's ID.
    func remove(_ id: Pass.ID) throws {
        guard !loadFailed else { throw CocoaError(.fileReadCorruptFile) }
        var updated = archive
        updated.passes.removeAll { $0.id == id }
        updated.pending.remove(id)
        if remote != nil { updated.removed = (updated.removed ?? []).union([id]) }
        try store.save(updated)
        archive = updated
    }

    /// Call when someone signs in. Passes stay hidden until the account is known.
    func accountMayHaveChanged() {
        guard remote != nil, !loadFailed else { return }
        archive.isConfirmed = false
        try? store.save(archive)
    }

    /// Uploads what is waiting and fetches what was added elsewhere. A call made while one is
    /// running is carried out after it.
    func sync() async {
        guard let remote, !loadFailed else { return }
        guard !isSyncing else {
            needsAnotherSync = true
            return
        }
        isSyncing = true
        defer { isSyncing = false }
        repeat {
            needsAnotherSync = false
            do {
                try await sync(with: remote)
                syncFailed = false
            } catch {
                syncFailed = true
            }
        } while needsAnotherSync
    }

    /// Uploads what is waiting and fetches the rest. Passes of another account are cleared first.
    ///
    /// - Parameter remote: The account to sync with.
    private func sync(with remote: any PassRemote) async throws {
        let owner = try await remote.accountID()
        if let previous = archive.ownerID, previous != owner {
            archive = PassArchive()
        }
        archive.ownerID = owner
        archive.isConfirmed = true
        try store.save(archive)

        for pass in archive.passes where archive.pending.contains(pass.id) {
            try await remote.save(pass, ownerID: owner)
            // It may have been replaced while uploading; then it is still waiting.
            if archive.passes.contains(pass) {
                archive.pending.remove(pass.id)
                try store.save(archive)
            }
        }

        for id in archive.removed ?? [] {
            try await remote.delete(id)
            archive.removed?.remove(id)
            try store.save(archive)
        }

        let fetched = try await remote.passes()
        // One may have been deleted while these were on their way.
        for pass in fetched where !archive.pending.contains(pass.id) && !(archive.removed ?? []).contains(pass.id) {
            if let index = archive.passes.firstIndex(where: { $0.id == pass.id }) {
                archive.passes[index] = pass
            } else {
                archive.passes.append(pass)
            }
        }
        try store.save(archive)
    }
}
