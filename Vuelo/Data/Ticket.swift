import Foundation
import SwiftData

enum SeatClass {
    static let economy = "Economy"
    static let premiumEconomy = "Premium Economy"
    static let business = "Business"
    static let first = "First"
    static let all = [economy, premiumEconomy, business, first]
}

struct Passenger: Codable, Hashable {
    var name: String
    var seat: String
}

@Model
final class Ticket {
    @Attribute(.unique) var id: UUID
    var airline: String
    var flightNumber: String
    var fromCode: String
    var fromCity: String
    var toCode: String
    var toCity: String
    var departure: Date
    var arrival: Date
    var seatClass: String
    var refundable: Bool
    var passengers: [Passenger]
    /// `PassBarcode.stored`, or empty for a ticket typed by hand.
    var barcode: String

    init(id: UUID = UUID(), airline: String, flightNumber: String, fromCode: String, fromCity: String,
         toCode: String, toCity: String, departure: Date, arrival: Date, seatClass: String,
         refundable: Bool, passengers: [Passenger], barcode: String) {
        self.id = id
        self.airline = airline
        self.flightNumber = flightNumber
        self.fromCode = fromCode
        self.fromCity = fromCity
        self.toCode = toCode
        self.toCity = toCity
        self.departure = departure
        self.arrival = arrival
        self.seatClass = seatClass
        self.refundable = refundable
        self.passengers = passengers
        self.barcode = barcode
    }

    /// Takes everything but the id from an edited copy.
    func update(from other: Ticket) {
        airline = other.airline
        flightNumber = other.flightNumber
        fromCode = other.fromCode
        fromCity = other.fromCity
        toCode = other.toCode
        toCity = other.toCity
        departure = other.departure
        arrival = other.arrival
        seatClass = other.seatClass
        refundable = other.refundable
        passengers = other.passengers
        barcode = other.barcode
    }
}
