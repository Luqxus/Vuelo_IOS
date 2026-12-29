import Foundation
import Observation

@Observable
final class AddFlightViewModel {
    enum Step: Equatable {
        case start, details, noPass
    }

    private(set) var step = Step.start
    /// The camera is up, in its own sheet.
    var isScanning = false
    private(set) var isReading = false
    /// The pass being checked; times are filled in from the fields below when saved.
    var draft: Pass?
    var departs: String {
        get { departsText }
        set { departsText = Self.formatTime(newValue) }
    }
    var arrives: String {
        get { arrivesText }
        set { arrivesText = Self.formatTime(newValue) }
    }
    private var departsText = ""
    private var arrivesText = ""
    private(set) var showsMissing = false
    private(set) var saveFailed = false

    /// Airport codes on the pass that the airport list doesn't have.
    private(set) var unknownAirports: [String] = []

    @ObservationIgnored private let airports: AirportDirectory?
    /// A file that "Upload pass" reads without asking, for UI tests.
    @ObservationIgnored let presetUpload: Data?
    @ObservationIgnored private let reader: any BarcodeReader
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let onSave: (Pass) throws -> Void

    init(reader: any BarcodeReader, airports: AirportDirectory? = nil, presetUpload: Data? = nil, now: @escaping () -> Date = Date.init,
         onSave: @escaping (Pass) throws -> Void) {
        self.reader = reader
        self.airports = airports
        self.presetUpload = presetUpload
        self.now = now
        self.onSave = onSave
    }

    /// Opens the camera.
    func scan() { isScanning = true }

    /// Goes back to choosing how to add a pass.
    func back() { step = .start }

    /// Reads the barcodes in a picture or PDF, and uses the first that is a boarding pass.
    ///
    /// - Parameter file: The file's contents, or nil if it couldn't be opened.
    func read(file: Data?) async {
        // The progress spinner is under the camera sheet.
        isScanning = false
        isReading = true
        let found = if let file { await reader.barcodes(in: file) } else { [String]() }
        isReading = false
        read(codes: found)
    }

    /// Uses the first code that is a boarding pass.
    ///
    /// - Parameter codes: What the barcodes say.
    func read(codes: [String]) {
        isScanning = false
        guard let (code, pass) = codes.lazy.compactMap({ code in Bcbp(code).map { (code, $0) } }).first else {
            step = .noPass
            return
        }
        let from = FlightDirectory.airport(pass.fromCode)
        let to = FlightDirectory.airport(pass.toCode)
        let fromListed = airports?.airport(pass.fromCode)
        let toListed = airports?.airport(pass.toCode)
        // Nothing is "unknown" while the list has not been downloaded.
        unknownAirports = airports?.isLoaded == true
            ? [(pass.fromCode, fromListed), (pass.toCode, toListed)].filter { $0.1 == nil }.map(\.0)
            : []
        let date = pass.date(near: now())
        // The list's full name, or else the short built-in one. The list has no cities.

        /// Picks an airport's name: the one in the list, or else the one built into the app.
        ///
        /// - Parameters:
        ///   - listed: The airport in the list, if it is there.
        ///   - builtIn: The name built into the app, if there is one.
        /// - Returns: The name, or an empty string if neither is known.
        func name(_ listed: Airport?, _ builtIn: String?) -> String {
            listed.map(\.name).flatMap { $0.isEmpty ? nil : $0 } ?? builtIn ?? ""
        }
        draft = Pass(
            airline: FlightDirectory.airline(pass.carrier), flightNumber: pass.flightNumber,
            fromCode: pass.fromCode, fromCity: from?.city ?? "", toCode: pass.toCode, toCity: to?.city ?? "",
            departure: date, arrival: date, passenger: pass.passenger, seat: pass.seat,
            fromAirport: name(fromListed, from?.name), toAirport: name(toListed, to?.name),
            seatClass: pass.seatClass, bookingReference: pass.bookingReference, barcode: code
        )
        departs = ""
        arrives = ""
        showsMissing = false
        saveFailed = false
        step = .details
    }

    var departureMinutes: Int? { Self.minutes(departs) }
    var arrivalMinutes: Int? { Self.minutes(arrives) }

    /// Saves the pass, if its times are filled in.
    ///
    /// - Returns: True when the pass was saved.
    func save() -> Bool {
        guard var pass = draft, let departure = departureMinutes, let arrival = arrivalMinutes else {
            showsMissing = true
            return false
        }
        let day = pass.departure
        pass.departure = day.addingTimeInterval(TimeInterval(departure * 60))
        // Landing at an earlier clock time than take-off means the next day.
        let nextDay = arrival < departure ? 86_400 : 0
        pass.arrival = day.addingTimeInterval(TimeInterval(arrival * 60 + nextDay))
        do {
            try onSave(pass)
            return true
        } catch {
            saveFailed = true
            return false
        }
    }

    /// Adds the colon to digits typed on a number pad.
    ///
    /// - Parameter text: What is in the field.
    /// - Returns: The time as HH:MM, as far as it has been typed.
    static func formatTime(_ text: String) -> String {
        let digits = String(text.filter(\.isNumber).prefix(4))
        guard digits.count > 2 else { return digits }
        return "\(digits.dropLast(2)):\(digits.suffix(2))"
    }

    /// Reads a time such as "14:05".
    ///
    /// - Parameter text: What is in the field.
    /// - Returns: The minutes since midnight, or nil if it isn't a time.
    static func minutes(_ text: String) -> Int? {
        let parts = text.split(separator: ":")
        guard parts.count == 2, parts[1].count == 2, let hour = Int(parts[0]), let minute = Int(parts[1]),
              (0..<24).contains(hour), (0..<60).contains(minute) else { return nil }
        return hour * 60 + minute
    }
}
