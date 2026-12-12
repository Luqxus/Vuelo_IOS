#if os(iOS)
import SwiftData
import SwiftUI

struct TicketListView: View {
    @Query private var tickets: [Ticket]
    @State private var adding = false

    private var active: [Ticket] { tickets.filter { FlightPhase($0) != .landed }.sorted { $0.departure < $1.departure } }
    private var past: [Ticket] { tickets.filter { FlightPhase($0) == .landed }.sorted { $0.departure > $1.departure } }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 14) {
                    if !active.isEmpty {
                        title(active.count == 1 ? "1 Active flight" : "\(active.count) Active flights")
                        cards(active)
                    }
                    if !past.isEmpty {
                        title("Past flights")
                        cards(past)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 96)
            }
            .overlay {
                if tickets.isEmpty {
                    Text("No tickets yet.\nTap + to add your first flight.")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Theme.ink)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                Button { adding = true } label: {
                    AppIcon("ic_plus")
                        .foregroundStyle(.white)
                        .frame(width: 56, height: 56)
                        .background(Theme.primary, in: .circle)
                }
                .accessibilityLabel("Add ticket")
                .accessibilityIdentifier("addButton")
                .padding(20)
            }
            .waveHeaderPage()
            .navigationTitle("Wallet")
            .navigationDestination(for: Ticket.self) { TicketDetailView(ticket: $0) }
            .fullScreenCover(isPresented: $adding) { AddTicketView() }
        }
        .tint(Theme.ink)
    }

    private func title(_ text: String) -> some View {
        Text(text).font(.title3.bold()).foregroundStyle(Theme.ink).padding(.top, 4)
    }

    private func cards(_ items: [Ticket]) -> some View {
        ForEach(items) { ticket in
            NavigationLink(value: ticket) { TicketCard(ticket: ticket) }
                .buttonStyle(.plain)
                .accessibilityIdentifier("ticketCard")
        }
    }
}

private struct TicketCard: View {
    let ticket: Ticket

    var body: some View {
        let phase = FlightPhase(ticket)
        VStack(spacing: 0) {
            HStack {
                Text(ticket.airline).font(.callout.weight(.semibold)).foregroundStyle(Theme.ink)
                Spacer()
                if let label = phase.label {
                    Text(label).font(.caption).foregroundStyle(Theme.green)
                }
            }
            RouteHeader(fromCode: ticket.fromCode, fromCity: ticket.fromCity, toCode: ticket.toCode, toCity: ticket.toCity)
                .padding(.top, 14)
            HStack {
                Text(ticket.departure.at(ticket.fromCode, "MMM d, HH:mm"))
                Spacer()
                Text(ticket.arrival.at(ticket.toCode, "HH:mm"))
            }
            .font(.caption)
            .foregroundStyle(Theme.ink)
            .padding(.top, 8)
            Theme.hairline.frame(height: 1).padding(.top, 14)
            HStack {
                Text(ticket.flightNumber).font(.subheadline).foregroundStyle(Theme.ink)
                Spacer()
                Text(ticket.seatClass).font(.footnote).foregroundStyle(Theme.primary)
            }
            .padding(.top, 12)
        }
        .padding(18)
        .background { WorldMapBackdrop() }
        .background(Theme.surface)
        .clipShape(.rect(cornerRadius: 20))
        .grayscale(phase == .landed ? 1 : 0)
        .opacity(phase == .landed ? 0.6 : 1)
        .accessibilityElement(children: .combine)
    }
}

#Preview("Wallet", traits: .vuelo) {
    TicketListView()
}
#endif
