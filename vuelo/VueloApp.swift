import SwiftData
import SwiftUI

@main struct VueloApp: App {
    @State private var services = AppServices.forLaunch()
    private let tickets = ModelContainer.tickets()

    init() {
        AppFonts.register()
    }

    var body: some Scene {
        WindowGroup {
            RootView(services: services)
        }
        .modelContainer(tickets)
    }
}
