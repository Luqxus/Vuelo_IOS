import Foundation
import Testing
@testable import vuelo

struct ReminderTests {
    private let english = Locale(identifier: "en_GB")

    @Test func remindsAnHourBeforeBoardingByTheAirportsClock() throws {
        var pass = try #require(Pass.samples().first)
        let boarding = try #require(pass.boarding)
        pass.gate = "B47"
        let johannesburg = try #require(TimeZone(identifier: "Africa/Johannesburg"))
        let reminder = BoardingReminders.reminder(for: pass, in: johannesburg, locale: english)
        #expect(reminder.at == boarding.addingTimeInterval(-3_600 - 7_200))
        #expect(reminder.title == "Boarding in 1 hour")
        #expect(reminder.body.hasSuffix("Gate B47."))
    }

    @Test func countsFromDepartureWhenThereIsNoBoardingTime() throws {
        var pass = try #require(Pass.samples().first)
        pass.boarding = nil
        let gmt = try #require(TimeZone(identifier: "GMT"))
        let reminder = BoardingReminders.reminder(for: pass, in: gmt, locale: english)
        #expect(reminder.at == pass.departure.addingTimeInterval(-5_400))
        #expect(reminder.title == "Your flight is coming up")
    }

    @Test func takesBackEverythingOnceThereAreNoPasses() async throws {
        let center = FakeNotifications()
        let pass = try #require(Pass.samples().first)
        let reminders = BoardingReminders(center: center, timeZone: { _ in .gmt }, now: { .distantPast })
        await reminders.update(passes: [pass], locale: english)
        #expect(center.waiting.map(\.id) == [BoardingReminders.id(of: pass)])
        await reminders.update(passes: [], locale: english)
        #expect(center.waiting.isEmpty && center.current.isEmpty)
    }

    @Test func sendsNothingForAnAirportWhoseTimeZoneIsUnknown() async throws {
        let center = FakeNotifications()
        let pass = try #require(Pass.samples().first)
        await BoardingReminders(center: center, now: { .distantPast }).update(passes: [pass], locale: english)
        #expect(center.waiting.isEmpty)
        #expect(center.current == [BoardingReminders.id(of: pass)])
    }
}

private final class FakeNotifications: NotificationScheduling {
    var waiting: [Reminder] = []
    var current: Set<String> = []

    func allowed() async -> Bool { true }

    func replace(with reminders: [Reminder], keeping current: Set<String>) async {
        waiting = reminders
        self.current = current
    }
}
