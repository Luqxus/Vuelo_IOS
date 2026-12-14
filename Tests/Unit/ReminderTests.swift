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
}
