import Foundation
import Observation

/// How late a flight runs, as last heard. The pass has no column for it, so it is kept on the phone,
/// where it still shows without a connection. The gate, terminal and times are saved on the pass itself.
nonisolated struct LiveDetails: Codable, Equatable {
    /// In seconds; zero when on time or early.
    var delay = 0

    /// A smaller delay isn't worth moving the times for.
    static let worthShowing = 300

    init(delay: Int = 0) {
        self.delay = delay
    }

    init(_ status: FlightStatus) {
        delay = max(0, status.departureDelay ?? 0)
    }

    var isDelayed: Bool { delay >= Self.worthShowing }

    /// Boarding, moved by the delay. It is only an estimate: the airline may not move it. The departure
    /// and arrival times are saved on the pass itself.
    func boarding(of pass: Pass) -> Date? {
        pass.boarding.map { isDelayed ? $0.addingTimeInterval(TimeInterval(delay)) : $0 }
    }
}

/// The latest live details of each pass.
@Observable
final class LiveDetailsStore {
    private static let key = "liveDetails"

    private(set) var details: [Pass.ID: LiveDetails] = [:]
    @ObservationIgnored private let defaults: UserDefaults?

    /// Without `defaults` nothing is kept, for previews and tests.
    init(defaults: UserDefaults? = nil) {
        self.defaults = defaults
        let kept = defaults?.data(forKey: Self.key).flatMap { try? JSONDecoder().decode([String: LiveDetails].self, from: $0) }
        for (id, entry) in kept ?? [:] {
            if let id = UUID(uuidString: id) { details[id] = entry }
        }
    }

    func record(_ status: FlightStatus, for pass: Pass) {
        let entry = LiveDetails(status)
        guard details[pass.id] != entry else { return }
        details[pass.id] = entry
        save()
    }

    /// Lets go of passes that are gone.
    func forget(except ids: Set<Pass.ID>) {
        let gone = details.keys.filter { !ids.contains($0) }
        guard !gone.isEmpty else { return }
        for id in gone { details[id] = nil }
        save()
    }

    private func save() {
        let text = Dictionary(uniqueKeysWithValues: details.map { ($0.key.uuidString, $0.value) })
        defaults?.set(try? JSONEncoder().encode(text), forKey: Self.key)
    }
}
