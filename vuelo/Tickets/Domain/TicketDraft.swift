import Foundation

nonisolated enum TicketError: String, Error {
    case airlineOrFlight = "Enter the airline and flight number."
    case airports = "Airport codes are three letters."
    case date = "Choose the date."
    case times = "Set the departure and arrival times."
    case passenger = "Add at least one passenger."
}

/// The fields a pass's barcode can state outright.
nonisolated enum LockedField: Hashable { case airline, flight, from, to, date }

/// A passenger being typed. The id keeps each row's fields its own when another row is removed.
nonisolated struct PassengerField: Identifiable, Equatable {
    let id = UUID()
    var name = ""
    var seat = ""
}

/// What the form holds.
nonisolated struct TicketDraft: Equatable {
    var airline = ""
    var flightNumber = ""
    var fromCode = ""
    var fromCity = ""
    var toCode = ""
    var toCity = ""
    var date: Date?
    var departs: Date?
    var arrives: Date?
    var seatClass = SeatClass.economy
    var refundable = false
    var passengers = [PassengerField()]
    var barcode = ""
    var locked: Set<LockedField> = []
    var yearAssumed = false

    init() {}

    init(pass: BoardingPass) {
        apply(pass)
    }

    /// Fills in what the pass carries. Times, other passengers and "refundable" are kept.
    mutating func apply(_ pass: BoardingPass) {
        airline = pass.airlineName
        flightNumber = pass.flightNumber
        fromCode = pass.fromCode
        fromCity = Airports.find(pass.fromCode)?.city ?? ""
        toCode = pass.toCode
        toCity = Airports.find(pass.toCode)?.city ?? ""
        date = pass.date
        seatClass = pass.seatClass
        passengers[0].name = pass.passengerName
        passengers[0].seat = pass.seat
        barcode = pass.barcode?.stored ?? ""
        yearAssumed = pass.yearAssumed
        // Without the code itself nothing is saved to contradict
        locked = []
        if pass.barcode != nil {
            locked = [.flight, .from, .to]
            if !pass.yearAssumed { locked.insert(.date) }
            if pass.airlineRecognised { locked.insert(.airline) }
        }
    }

    init(ticket: Ticket) {
        airline = ticket.airline
        flightNumber = ticket.flightNumber
        fromCode = ticket.fromCode
        fromCity = ticket.fromCity
        toCode = ticket.toCode
        toCity = ticket.toCity
        (date, departs) = Self.local(ticket.departure, Airports.zone(of: ticket.fromCode))
        arrives = Self.local(ticket.arrival, Airports.zone(of: ticket.toCode)).1
        seatClass = ticket.seatClass
        refundable = ticket.refundable
        passengers = ticket.passengers.map { PassengerField(name: $0.name, seat: $0.seat) }
        if passengers.isEmpty { passengers = [PassengerField()] }
        barcode = ticket.barcode
        locked = lockedByStoredPass()
    }

    /// Only what the stored pass states outright, and the ticket still agrees with: a guessed year or an unknown
    /// airline stays correctable.
    private func lockedByStoredPass() -> Set<LockedField> {
        guard let stored = PassBarcode(stored: barcode), let pass = Bcbp.parse(stored.text) else { return [] }
        var result: Set<LockedField> = []
        if flightNumber == pass.flightNumber { result.insert(.flight) }
        if fromCode == pass.fromCode { result.insert(.from) }
        if toCode == pass.toCode { result.insert(.to) }
        if !pass.yearAssumed, date == pass.date { result.insert(.date) }
        if pass.airlineRecognised, airline == pass.airlineName { result.insert(.airline) }
        return result
    }

    /// An exact moment as the (date, clock time) read at the airport, both held in UTC.
    private static func local(_ moment: Date, _ zone: TimeZone) -> (Date?, Date?) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let p = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: moment)
        return (Calendar.utc.date(from: DateComponents(year: p.year, month: p.month, day: p.day)),
                Calendar.utc.date(from: DateComponents(year: 2000, month: 1, day: 1, hour: p.hour, minute: p.minute)))
    }

    /// The first problem found, or the normalised ticket.
    func validated(id: UUID = UUID()) -> Result<Ticket, TicketError> {
        func trim(_ s: String) -> String { s.trimmingCharacters(in: .whitespaces) }
        let from = trim(fromCode).uppercased(), to = trim(toCode).uppercased()
        func isCode(_ s: String) -> Bool { s.count == 3 && s.allSatisfy(\.isLetter) }

        if trim(airline).isEmpty || trim(flightNumber).isEmpty { return .failure(.airlineOrFlight) }
        if !isCode(from) || !isCode(to) { return .failure(.airports) }
        guard let date else { return .failure(.date) }
        guard let departs, let arrives else { return .failure(.times) }
        let people = passengers
            .map { Passenger(name: trim($0.name), seat: trim($0.seat).uppercased()) }
            .filter { !$0.name.isEmpty }
        if people.isEmpty { return .failure(.passenger) }

        let (departure, arrival) = FlightSchedule.resolve(date: date, departs: departs, arrives: arrives, from: from, to: to)
        return .success(Ticket(
            id: id, airline: trim(airline), flightNumber: trim(flightNumber).uppercased(),
            fromCode: from, fromCity: trim(fromCity).isEmpty ? Airports.find(from)?.city ?? from : trim(fromCity),
            toCode: to, toCity: trim(toCity).isEmpty ? Airports.find(to)?.city ?? to : trim(toCity),
            departure: departure, arrival: arrival, seatClass: seatClass, refundable: refundable,
            passengers: people, barcode: barcode
        ))
    }
}
