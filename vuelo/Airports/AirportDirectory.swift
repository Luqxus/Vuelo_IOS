import Foundation
import SwiftData

/// The list of airports: kept on the phone, so it works offline, and refreshed from the server.
///
/// Only changed rows are fetched. A row deleted on the server is never noticed: switch it off
/// (`active`) instead.
final class AirportDirectory {
    static let refreshInterval: TimeInterval = 24 * 60 * 60

    private enum Key {
        static let changedSince = "airportsChangedSince"
        static let checkedAt = "airportsCheckedAt"
    }

    private let container: ModelContainer
    private let remote: (any AirportRemote)?
    private let defaults: UserDefaults
    private let now: () -> Date
    private var isRefreshing = false

    init(container: ModelContainer, remote: (any AirportRemote)? = nil, defaults: UserDefaults = .standard,
         now: @escaping () -> Date = Date.init) {
        self.container = container
        self.remote = remote
        self.defaults = defaults
        self.now = now
    }

    /// The database on this phone, or one in memory if it can't be opened.
    ///
    /// - Parameter remote: Where changes to the list come from.
    /// - Returns: The directory.
    static func onDisk(remote: any AirportRemote) -> AirportDirectory {
        let schema = Schema([AirportRecord.self])
        do {
            let configuration = ModelConfiguration("Airports", schema: schema)
            return AirportDirectory(container: try ModelContainer(for: schema, configurations: configuration),
                                    remote: remote)
        } catch {
            print("Could not open the airport database: \(error)")
            return inMemory(remote: remote)
        }
    }

    /// For previews and tests, and for running without a server.
    ///
    /// - Parameters:
    ///   - remote: Where changes to the list come from, if anywhere.
    ///   - defaults: Where the time of the last check is kept.
    ///   - now: Gives the current time.
    /// - Returns: The directory.
    static func inMemory(remote: (any AirportRemote)? = nil, defaults: UserDefaults = .standard,
                         now: @escaping () -> Date = Date.init) -> AirportDirectory {
        let schema = Schema([AirportRecord.self])
        // A new name each time, so two directories don't share a store.
        let configuration = ModelConfiguration(UUID().uuidString, schema: schema, isStoredInMemoryOnly: true)
        do {
            return AirportDirectory(container: try ModelContainer(for: schema, configurations: configuration),
                                    remote: remote, defaults: defaults, now: now)
        } catch {
            fatalError("Could not create an in-memory airport database: \(error)")
        }
    }

    /// False until the list has been downloaded.
    var isLoaded: Bool { count > 0 }

    var count: Int {
        (try? container.mainContext.fetchCount(FetchDescriptor<AirportRecord>())) ?? 0
    }

    /// Finds an airport in the list kept on the phone.
    ///
    /// - Parameter code: The airport's IATA code, such as "LHR".
    /// - Returns: The airport, or nil if it isn't in the list.
    func airport(_ code: String) -> Airport? {
        var descriptor = FetchDescriptor<AirportRecord>(predicate: #Predicate { $0.code == code })
        descriptor.fetchLimit = 1
        return try? container.mainContext.fetch(descriptor).first?.airport
    }

    /// Fetches what changed, at most once a day once there is a list. Failures are left for next time.
    func refresh() async {
        guard let remote, !isRefreshing else { return }
        let checkedAt = defaults.object(forKey: Key.checkedAt) as? Date
        // An empty database means the list is gone or was never fetched: take all of it.
        let since = isLoaded ? defaults.string(forKey: Key.changedSince) : nil
        if since != nil, let checkedAt, now().timeIntervalSince(checkedAt) < Self.refreshInterval { return }

        isRefreshing = true
        defer { isRefreshing = false }
        do {
            let writer = await Self.writer(for: container)
            var latest = since
            var after: String?
            repeat {
                let page = try await remote.changes(since: since, after: after)
                try await writer.apply(page)
                latest = (page.map(\.updatedAt) + [latest].compactMap { $0 }).max()
                after = page.count == type(of: remote).pageSize ? page.last?.rowID : nil
            } while after != nil
            // Remembered only when every page arrived, so an interrupted download starts again.
            if let latest {
                defaults.set(latest, forKey: Key.changedSince)
                defaults.set(now(), forKey: Key.checkedAt)
            }
        } catch {
            print("Could not refresh the airports: \(error)")
        }
    }

    /// A model actor works on the thread that made it, so it is made off the main one.
    ///
    /// - Parameter container: The database to write to.
    /// - Returns: The writer.
    private nonisolated static func writer(for container: ModelContainer) async -> AirportWriter {
        await Task.detached { AirportWriter(modelContainer: container) }.value
    }
}
