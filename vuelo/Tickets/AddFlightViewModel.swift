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
    /// The times were read from the picture, and are only a first guess.
    private(set) var timesWereRead = false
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

    func scan() { isScanning = true }
    func back() { step = .start }

    func read(file: Data?) async {
        // The progress spinner is under the camera sheet.
        isScanning = false
        isReading = true
        let found = if let file { await reader.barcodes(in: file) } else { [String]() }
        // Only a boarding pass has times worth reading.
        var times = PrintedTimes()
        if let file, found.contains(where: { Bcbp($0) != nil }) { times = await reader.printedTimes(in: file) }
        isReading = false
        read(codes: found, times: times)
    }

    /// Uses the first code that is a boarding pass. `times` are what was printed on it, if anything.
    func read(codes: [String], times: PrintedTimes = PrintedTimes()) {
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
        func name(_ listed: Airport?, _ builtIn: String?) -> String {
            listed.map(\.name).flatMap { $0.isEmpty ? nil : $0 } ?? builtIn ?? ""
        }
        draft = Pass(
            airline: FlightDirectory.airline(pass.carrier), flightNumber: pass.flightNumber,
            fromCode: pass.fromCode, fromCity: from?.city ?? "", toCode: pass.toCode, toCity: to?.city ?? "",
            departure: date, arrival: nil, passenger: pass.passenger, seat: pass.seat,
            fromAirport: name(fromListed, from?.name), toAirport: name(toListed, to?.name),
            seatClass: pass.seatClass, bookingReference: pass.bookingReference, barcode: code
        )
        departsText = times.departs.map(Self.clock) ?? ""
        arrivesText = times.arrives.map(Self.clock) ?? ""
        timesWereRead = !times.isEmpty
        showsMissing = false
        saveFailed = false
        step = .details
    }

    var departureMinutes: Int? { Self.minutes(departs) }
    var arrivalMinutes: Int? { Self.minutes(arrives) }
    /// Landing is optional, but what is typed has to be a time.
    var arrivalIsValid: Bool { arrives.isEmpty || arrivalMinutes != nil }

    /// Returns true when the pass was saved.
    func save() -> Bool {
        guard var pass = draft, let departure = departureMinutes, arrivalIsValid else {
            showsMissing = true
            return false
        }
        let day = pass.departure
        pass.departure = day.addingTimeInterval(TimeInterval(departure * 60))
        // Landing at an earlier clock time than take-off means the next day.
        pass.arrival = arrivalMinutes.map { arrival in
            day.addingTimeInterval(TimeInterval(arrival * 60 + (arrival < departure ? 86_400 : 0)))
        }
        do {
            try onSave(pass)
            return true
        } catch {
            saveFailed = true
            return false
        }
    }

    static func clock(_ minutes: Int) -> String {
        String(format: "%02d:%02d", minutes / 60, minutes % 60)
    }

    /// Digits typed on a number pad, shown as HH:MM.
    static func formatTime(_ text: String) -> String {
        let digits = String(text.filter(\.isNumber).prefix(4))
        guard digits.count > 2 else { return digits }
        return "\(digits.dropLast(2)):\(digits.suffix(2))"
    }

    static func minutes(_ text: String) -> Int? {
        let parts = text.split(separator: ":")
        guard parts.count == 2, parts[1].count == 2, let hour = Int(parts[0]), let minute = Int(parts[1]),
              (0..<24).contains(hour), (0..<60).contains(minute) else { return nil }
        return hour * 60 + minute
    }
}
