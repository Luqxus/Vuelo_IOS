import Foundation
import Testing
@testable import vuelo

struct AppearanceTests {
    @Test func followsTheIPhoneUntilOneIsChosenAndKeepsIt() throws {
        let defaults = try #require(UserDefaults(suiteName: "vuelo.tests.appearance"))
        defaults.removePersistentDomain(forName: "vuelo.tests.appearance")
        let settings = AppearanceSettings(defaults: defaults)
        #expect(settings.chosen == .system)
        settings.choose(.light)
        #expect(AppearanceSettings(defaults: defaults).chosen == .light)
    }
}
