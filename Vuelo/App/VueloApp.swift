import SwiftData
import SwiftUI

@main
struct VueloApp: App {
    private let container = Self.makeContainer()

    var body: some Scene {
        WindowGroup {
            TicketListView()
        }
        .modelContainer(container)
    }

    @MainActor
    private static func makeContainer() -> ModelContainer {
#if DEBUG
        // UI tests: a throwaway store with made-up tickets, so real ones are never touched
        if ProcessInfo.processInfo.arguments.contains("-uiTesting") {
            return SampleData.container()
        }
#endif
        do {
            return try ModelContainer(for: Ticket.self)
        } catch {
            fatalError("The ticket store could not be opened: \(error)")
        }
    }
}
