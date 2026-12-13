import Foundation
import Testing
@testable import vuelo

/// A server whose rows are set by the test.
private final class FakeAirports: AirportRemote {
    static let pageSize = 2
    var rows: [AirportChange] = []
    var isOffline = false
    var requests: [String?] = []

    func set(_ code: String, _ name: String, active: Bool = true, at time: String) {
        rows.removeAll { $0.rowID == code }
        rows.append(AirportChange(
            airport: Airport(code: code, name: name, country: "ZA", latitude: -26.1, longitude: 28.2),
            isActive: active, updatedAt: time, rowID: code))
    }

    func changes(since: String?, after: String?) async throws -> [AirportChange] {
        if isOffline { throw URLError(.notConnectedToInternet) }
        requests.append(since)
        let matching = rows.filter { since == nil || $0.updatedAt >= since! }.sorted { $0.updatedAt < $1.updatedAt }
        let start = after.flatMap { id in matching.firstIndex { $0.rowID == id }.map { $0 + 1 } } ?? 0
        return Array(matching.dropFirst(start).prefix(Self.pageSize))
    }
}

private final class Clock {
    var now = Date(timeIntervalSince1970: 1_797_163_200)
}

struct AirportDirectoryTests {
    private let remote = FakeAirports()
    private let clock = Clock()
    private let directory: AirportDirectory

    init() {
        remote.set("JNB", "OR Tambo", at: "2026-01-01")
        remote.set("CPT", "Cape Town", at: "2026-01-02")
        remote.set("DUR", "King Shaka", at: "2026-01-03")
        let defaults = UserDefaults(suiteName: "airports-" + UUID().uuidString)!
        directory = .inMemory(remote: remote, defaults: defaults) { [clock] in clock.now }
    }

    private func nextDay() { clock.now += AirportDirectory.refreshInterval + 1 }

    @Test func theFirstRefreshTakesEveryPage() async {
        #expect(!directory.isLoaded)
        await directory.refresh()
        #expect(directory.count == 3)
        #expect(directory.airport("DUR")?.name == "King Shaka")
        #expect(directory.airport("DUR")?.latitude == -26.1)
        #expect(directory.airport("XXX") == nil)
    }

    @Test func laterOnlyChangesAreFetchedOnceADay() async {
        await directory.refresh()
        remote.requests = []
        await directory.refresh()
        #expect(remote.requests.isEmpty)

        remote.set("JNB", "O. R. Tambo International", at: "2026-02-01")
        remote.set("PLZ", "Chief Dawid Stuurman", at: "2026-02-02")
        remote.set("CPT", "Cape Town", active: false, at: "2026-02-03")
        nextDay()
        await directory.refresh()

        #expect(remote.requests.first == "2026-01-03")
        #expect(directory.airport("JNB")?.name == "O. R. Tambo International")
        #expect(directory.airport("PLZ") != nil)
        #expect(directory.airport("CPT") == nil)
        #expect(directory.count == 3)
    }

    @Test func offlineTheListStaysAndIsAskedForAgain() async {
        await directory.refresh()
        nextDay()
        remote.isOffline = true
        await directory.refresh()
        #expect(directory.count == 3)

        remote.isOffline = false
        remote.requests = []
        await directory.refresh()
        #expect(!remote.requests.isEmpty)
    }

    @Test func aCodeMissingFromTheListIsPointedOut() async {
        await directory.refresh()
        let model = AddFlightViewModel(reader: VisionBarcodeReader(), airports: directory) { _ in }
        model.read(codes: [Pass.samples()[0].barcode]) // LHR to JFK
        #expect(model.unknownAirports == ["LHR", "JFK"])
    }

    @Test func nothingIsPointedOutBeforeTheListArrives() {
        let model = AddFlightViewModel(reader: VisionBarcodeReader(), airports: directory) { _ in }
        model.read(codes: [Pass.samples()[0].barcode])
        #expect(model.unknownAirports.isEmpty)
        #expect(model.draft?.fromAirport == "Heathrow")
    }
}
