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

    @ObservationIgnored private let library: PassLibrary
    @ObservationIgnored private let reader: any BarcodeReader
    @ObservationIgnored private let airports: AirportDirectory?
    @ObservationIgnored private let presetUpload: Data?
    @ObservationIgnored private let now: () -> Date

    init(library: PassLibrary, airports: AirportDirectory? = nil,
         reader: any BarcodeReader = VisionBarcodeReader(), presetUpload: Data? = nil,
         now: @escaping () -> Date = Date.init) {
        self.library = library
        self.airports = airports
        self.reader = reader
        self.presetUpload = presetUpload
        self.now = now
    }

    /// Passes kept only on this phone.
    convenience init(store: any PassStore, now: @escaping () -> Date = Date.init) {
        self.init(library: PassLibrary(store: store), now: now)
    }

    var passes: [Pass] { library.passes }
    var loadFailed: Bool { library.loadFailed }
    var isBackedUp: Bool { library.isBackedUp }
    var showsNotBackedUp: Bool { library.syncFailed && library.hasPending }

    var openID: Pass.ID? {
        switch choice {
        case .first: passes.first?.id
        case .pass(let id): id
        case .none: nil
        }
    }

    var openIndex: Int? { passes.firstIndex { $0.id == openID } }
    var countText: String { passes.count == 1 ? "1 pass" : "\(passes.count) passes" }

    func day(of pass: Pass) -> String { PassFormat.day(pass.departure, today: now()) }

    /// Opens a closed pass, or closes the open one.
    func tap(_ pass: Pass) {
        choice = openID == pass.id ? .none : .pass(pass.id)
    }

    func addFlight() { isAddingFlight = true }
    func sync() async { await library.sync() }

    func addFlightViewModel() -> AddFlightViewModel {
        AddFlightViewModel(reader: reader, airports: airports, presetUpload: presetUpload, now: now, onSave: add)
    }

    /// Saves a pass, opens it and uploads it.
    func add(_ pass: Pass) throws {
        choice = .pass(try library.add(pass))
        Task { await library.sync() }
    }
}
