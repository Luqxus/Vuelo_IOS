#if DEBUG
import Foundation
import SwiftData

enum SampleData {
    @MainActor
    static func container() -> ModelContainer {
        let container = try! ModelContainer(for: Ticket.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let soon = Date.now.addingTimeInterval(10 * 86_400)
        let pass = "M1TRAVELLER/ALEX      EABC123 HLACPTFA 0351 046Y022C0001 100"
        container.mainContext.insert(Ticket(
            airline: "FlySafair", flightNumber: "FA351", fromCode: "HLA", fromCity: "Johannesburg",
            toCode: "CPT", toCity: "Cape Town", departure: soon, arrival: soon.addingTimeInterval(8100),
            seatClass: SeatClass.economy, refundable: true,
            passengers: [Passenger(name: "Alex Traveller", seat: "22C")],
            barcode: PassBarcode(format: .pdf417, text: pass).stored))
        container.mainContext.insert(Ticket(
            airline: "South African Airways", flightNumber: "SA222", fromCode: "JNB", fromCity: "Johannesburg",
            toCode: "GRU", toCity: "São Paulo", departure: soon.addingTimeInterval(86_400),
            arrival: soon.addingTimeInterval(123_000), seatClass: SeatClass.economy, refundable: false,
            passengers: [Passenger(name: "Alex Traveller", seat: "41C")], barcode: ""))
        return container
    }
}
#endif
