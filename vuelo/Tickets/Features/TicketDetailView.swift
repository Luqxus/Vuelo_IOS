#if os(iOS)
import SwiftData
import SwiftUI

struct TicketDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let ticket: Ticket
    @State private var editing = false
    @State private var confirmingDelete = false

    var body: some View {
        ScrollView {
            BoardingCard(ticket: ticket).padding(16)
        }
        .waveHeaderPage()
        .toolbar {
            Menu {
                Button("Edit", systemImage: "pencil") { editing = true }
                Button("Delete", systemImage: "trash", role: .destructive) { confirmingDelete = true }
            } label: {
                AppIcon("ic_more_vert")
            }
            .accessibilityLabel("More")
        }
        .confirmationDialog("Remove ticket?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                context.delete(ticket)
                dismiss()
            }
        } message: {
            Text("\(ticket.flightNumber) will be deleted from this device.")
        }
        .fullScreenCover(isPresented: $editing) { AddTicketView(editing: ticket) }
    }
}

private struct BoardingCard: View {
    let ticket: Ticket

    var body: some View {
        let boarding = ticket.departure.addingTimeInterval(-40 * 60)
        VStack(alignment: .leading, spacing: 20) {
            if let label = FlightPhase(ticket).label {
                Text(label).font(.footnote).foregroundStyle(Theme.green).frame(maxWidth: .infinity)
            }
            HStack(alignment: .top) {
                value("Boarding", boarding.at(ticket.fromCode, "HH:mm"), caption: boarding.at(ticket.fromCode, "EEE, d MMM"))
                value("Departure", ticket.departure.at(ticket.fromCode, "HH:mm"), .center)
                value("Arrival", ticket.arrival.at(ticket.toCode, "HH:mm"), .trailing,
                      caption: ticket.arrival.at(ticket.toCode, "EEE, d MMM"))
            }
            RouteHeader(fromCode: ticket.fromCode, fromCity: ticket.fromCity,
                        toCode: ticket.toCode, toCity: ticket.toCity, codeSize: 38)
                .padding(.vertical, 6)
            value(ticket.passengers.count == 1 ? "Passenger" : "Passengers",
                  ticket.passengers.map(\.name).joined(separator: "\n"))
            HStack(alignment: .top) {
                value("Flight", ticket.flightNumber)
                // The gate comes from live flight data, which is not ported yet
                value("Gate", "—", .center)
                value("Seat", seats, .trailing)
            }
            HStack(alignment: .top) {
                value("Airline", ticket.airline)
                value("Class", ticket.seatClass, .trailing)
            }
            if ticket.refundable {
                Text("Refundable")
                    .font(.caption)
                    .foregroundStyle(Theme.green)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Theme.greenTint, in: .capsule)
                    .padding(.top, -8)
            }
            // Only a ticket added from its pass has a code to show
            if let barcode = PassBarcode(stored: ticket.barcode) {
                DashedLine()
                PassBarcodeImage(barcode: barcode)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 22)
        .background(Theme.surface, in: .rect(cornerRadius: 28))
    }

    private var seats: String {
        let all = ticket.passengers.map(\.seat).filter { !$0.isEmpty }
        return all.isEmpty ? "—" : all.joined(separator: ", ")
    }

    private func value(_ label: String, _ text: String, _ alignment: HorizontalAlignment = .leading, caption: String? = nil) -> some View {
        VStack(alignment: alignment, spacing: 1) {
            Text(label).font(.footnote).foregroundStyle(Theme.muted)
            Text(text).font(.callout.weight(.semibold)).foregroundStyle(Theme.ink)
            if let caption { Text(caption).font(.footnote).foregroundStyle(Theme.muted) }
        }
        .frame(maxWidth: .infinity, alignment: Alignment(horizontal: alignment, vertical: .top))
        .accessibilityElement(children: .combine)
    }
}

#Preview("Boarding card", traits: .vuelo) {
    NavigationStack {
        TicketDetailView(ticket: .preview)
    }
}
#endif
