import SwiftUI

/// The whole boarding pass, as shown on its own screen and in the picture that is saved or shared.
struct PassTicket: View {
    let pass: Pass
    /// How late the flight runs.
    var live: LiveDetails?
    var isExpired = false
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(spacing: 0) {
            AirlineBand(airline: pass.airline, flight: pass.flightNumber)
            TicketRoute(pass: pass)
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 16) {
                GridRow {
                    TicketValue("DEPARTS", PassFormat.time(pass.departure),
                                changed: live?.isDelayed == true)
                    TicketValue("ARRIVES", pass.arrival.map(PassFormat.time) ?? "–")
                    TicketValue("DATE", PassFormat.day(pass.departure, today: .distantPast, locale: locale))
                }
                GridRow {
                    TicketValue("BOARDS", (live?.boarding(of: pass) ?? pass.boarding).map(PassFormat.time) ?? "–",
                                changed: live?.isDelayed == true && pass.boarding != nil)
                    TicketValue("TERMINAL", pass.terminal ?? "–")
                    TicketValue("GATE", pass.gate ?? "–")
                }
                GridRow {
                    TicketValue("SEAT", pass.seat.isEmpty ? "–" : pass.seat)
                    TicketValue("CLASS", SeatClass.short(pass.seatClass).string(in: locale))
                    TicketValue("BOOKING", pass.bookingReference.isEmpty ? "–" : pass.bookingReference)
                }
            }
            .padding(.horizontal, 20)
            TearLine().padding(.vertical, 6)
            if pass.barcode.isEmpty {
                Text("No barcode on this pass")
                    .font(.inter(12, semibold: true))
                    .foregroundStyle(.steelGray)
                    .padding(.vertical, 28)
            } else {
                Text("SCAN AT THE GATE").font(.monoRegular(10)).foregroundStyle(.steelGray)
                PassBarcodeImage(message: pass.barcode)
                    .frame(height: 84)
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 24)
                    .opacity(isExpired ? 0.25 : 1)
                    .overlay { if isExpired { stamp.padding(.bottom, 16) } }
            }
            if isExpired, pass.barcode.isEmpty { stamp.padding(.bottom, 24) }
        }
        .background(.pureWhite)
        .clipShape(.rect(cornerRadius: 20))
    }

    private var stamp: some View {
        Text("EXPIRED")
            .font(.mono(18))
            .tracking(2)
            .foregroundStyle(.coral)
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .background(.pureWhite)
    }
}

#if DEBUG
#Preview("Ticket", traits: .vuelo) {
    PassTicket(pass: Pass.samples()[0])
        .padding(24)
        .background(.screenBackground)
}

#Preview("Expired ticket", traits: .vuelo) {
    PassTicket(pass: Pass.samples()[0], isExpired: true)
        .padding(24)
        .background(.screenBackground)
}
#endif
