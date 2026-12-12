import SwiftUI

@main struct VueloApp: App {
    @State private var services = AppServices.forLaunch()

    init() {
        AppFonts.register()
    }

    var body: some Scene {
        WindowGroup {
            RootView(services: services)
        }
    }
}
