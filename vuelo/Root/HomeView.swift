import SwiftUI

/// What you see once signed in and unlocked.
struct HomeView: View {
    var body: some View {
        #if os(iOS)
        TicketListView()
        #else
        ContentUnavailableView("Tickets are on iPhone", systemImage: "airplane")
        #endif
    }
}

#Preview("Home", traits: .vuelo) {
    HomeView()
}
