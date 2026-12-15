import Foundation
import Observation

@Observable
final class HomeViewModel {
    /// Which card is open: the first one until the user chooses, then theirs, or none.
    private enum Choice {
        case first, pass(Pass.ID), none
    }

    private var choice = Choice.first
    var isAddingFlight = false
    var isShowingSettings = false
    var isShowingNotifications = false
    /// The pass whose details screen is open.
    var detailsPass: Pass?

    @ObservationIgnored private let library: PassLibrary
    @ObservationIgnored private let reader: any BarcodeReader
    @ObservationIgnored private let airports: AirportDirectory?
    @ObservationIgnored private let account: AccountStore?
    @ObservationIgnored private let presetUpload: Data?
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let flights: FlightTracker

    init(library: PassLibrary, airports: AirportDirectory? = nil, account: AccountStore? = nil,
         reader: any BarcodeReader = VisionBarcodeReader(), presetUpload: Data? = nil,
         flights: FlightTracker = FlightTracker(), now: @escaping () -> Date = Date.init) {
        self.flights = flights
        self.library = library
        self.airports = airports
        self.account = account
        self.reader = reader
        self.presetUpload = presetUpload
        self.now = now
    }

    /// Passes kept only on this phone.
    convenience init(store: any PassStore, now: @escaping () -> Date = Date.init) {
        self.init(library: PassLibrary(store: store), now: now)
    }

    /// Flights still to come in departure order, then the expired ones, the latest first.
    var passes: [Pass] {
        let all = library.passes
        return all.filter { !isExpired($0) } + all.filter(isExpired).reversed()
    }
    func isExpired(_ pass: Pass) -> Bool { pass.isExpired(today: now()) }
    var loadFailed: Bool { library.loadFailed }
    var isBackedUp: Bool { library.isBackedUp }
    var showsNotBackedUp: Bool { library.syncFailed && library.hasPending }

    var openID: Pass.ID? {
        switch choice {
        case .first: passes.first?.id
        // A deleted pass hands over to the first one.
        case .pass(let id): passes.contains { $0.id == id } ? id : passes.first?.id
        case .none: nil
        }
    }

    var openIndex: Int? { passes.firstIndex { $0.id == openID } }
    var countText: LocalizedStringResource {
        showsNotBackedUp ? "\(passes.count) passes · not backed up" : "\(passes.count) passes"
    }

    func day(of pass: Pass, locale: Locale) -> String {
        PassFormat.day(pass.departure, today: now(), locale: locale)
    }

    /// Opens a closed pass, or closes the open one.
    func tap(_ pass: Pass) {
        choice = openID == pass.id ? .none : .pass(pass.id)
    }

    func showDetails(of pass: Pass) { detailsPass = pass }

    /// How late a pass's flight was last heard to run.
    func live(for pass: Pass) -> LiveDetails? { flights.live.details[pass.id] }

    /// Asks after the next flight, so that its gate and times are current. Each look-up costs money,
    /// so only that one is asked about; the tracker remembers answers for a while.
    /// `also` is a pass just added, which is asked about too.
    func refreshLive(also added: Pass.ID? = nil) async {
        if let next = passes.first(where: { !isExpired($0) }) { _ = await flights.tracking(of: next) }
        if let added, let pass = library.passes.first(where: { $0.id == added }) { _ = await flights.tracking(of: pass) }
        // Not while the passes couldn't be read: they aren't gone.
        if !library.loadFailed { flights.live.forget(except: Set(library.passes.map(\.id))) }
    }

    func detailsViewModel(for pass: Pass) -> PassDetailsViewModel {
        PassDetailsViewModel(pass: pass, flights: flights, now: now(), onDelete: delete)
    }

    /// Removes a pass here and, when it can be reached, from the account.
    func delete(_ id: Pass.ID) throws {
        try library.remove(id)
        Task { await library.sync() }
    }

    /// Empty until the account has been read.
    var initials: String { account?.initials ?? "" }

    func addFlight() { isAddingFlight = true }
    func showSettings() { isShowingSettings = true }
    func showNotifications() { isShowingNotifications = true }
    func loadAccount() async { await account?.refresh() }
    func sync() async { await library.sync() }

    func addFlightViewModel() -> AddFlightViewModel {
        AddFlightViewModel(reader: reader, airports: airports, presetUpload: presetUpload, now: now, onSave: add)
    }

    /// Saves a pass, opens it and uploads it.
    func add(_ pass: Pass) throws {
        let id = try library.add(pass)
        choice = .pass(id)
        Task {
            await library.sync()
            // Times read from a picture may be wrong, or the flight may have moved: ask the airline.
            await refreshLive(also: id)
        }
    }
}
