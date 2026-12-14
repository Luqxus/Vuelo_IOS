import SwiftUI
import UserNotifications

@main struct VueloApp: App {
    @State private var services = AppServices.forLaunch()

    init() {
        AppFonts.register()
        UNUserNotificationCenter.current().delegate = NotificationPresenter.shared
    }

    var body: some Scene {
        WindowGroup {
            RootView(services: services)
        }
    }
}
