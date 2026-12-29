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

    /// Checks whether a pass's flight is over.
    ///
    /// - Parameter pass: The pass.
    /// - Returns: True from the day after it lands.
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

    /// Writes the day a pass is for.
    ///
    /// - Parameters:
    ///   - pass: The pass.
    ///   - locale: The language to use.
    /// - Returns: "TODAY", or a date such as "22 DEC".
    func day(of pass: Pass, locale: Locale) -> String {
        PassFormat.day(pass.departure, today: now(), locale: locale)
    }

    /// Opens a closed pass, or closes the open one.
    ///
    /// - Parameter pass: The pass that was tapped.
    func tap(_ pass: Pass) {
        choice = openID == pass.id ? .none : .pass(pass.id)
    }

    /// Opens a pass's details.
    ///
    /// - Parameter pass: The pass.
    func showDetails(of pass: Pass) { detailsPass = pass }

    /// Makes the view model for a pass's details.
    ///
    /// - Parameter pass: The pass.
    /// - Returns: A new view model.
    func detailsViewModel(for pass: Pass) -> PassDetailsViewModel {
        PassDetailsViewModel(pass: pass, flights: flights, now: now(), onDelete: delete)
    }

    /// Removes a pass here and, when it can be reached, from the account.
    ///
    /// - Parameter id: The pass's ID.
    func delete(_ id: Pass.ID) throws {
        try library.remove(id)
        Task { await library.sync() }
    }

    /// Empty until the account has been read.
    var initials: String { account?.initials ?? "" }

    /// Opens the sheet for adding a flight.
    func addFlight() { isAddingFlight = true }

    /// Opens Settings.
    func showSettings() { isShowingSettings = true }

    /// Opens the notifications.
    func showNotifications() { isShowingNotifications = true }

    /// Fetches the person's name and email.
    func loadAccount() async { await account?.refresh() }

    /// Brings the passes on the phone and in the account together.
    func sync() async { await library.sync() }

    /// Makes the view model for adding a flight.
    ///
    /// - Returns: A new view model.
    func addFlightViewModel() -> AddFlightViewModel {
        AddFlightViewModel(reader: reader, airports: airports, presetUpload: presetUpload, now: now, onSave: add)
    }

    /// Saves a pass, opens it and uploads it.
    ///
    /// - Parameter pass: The new pass.
    func add(_ pass: Pass) throws {
        choice = .pass(try library.add(pass))
        Task { await library.sync() }
    }
}
