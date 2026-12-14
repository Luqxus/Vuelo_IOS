import Foundation
import Testing
@testable import vuelo

struct WeatherTests {
    private static func date(_ text: String) -> Date { try! Date(text, strategy: .iso8601) }

    private static let reply = Data("""
    {"utc_offset_seconds": -18000, "hourly": {
      "time": ["2026-12-20T11:00", "2026-12-20T12:00"],
      "temperature_2m": [-2.4, 1], "apparent_temperature": [-6, -3], "weather_code": [0, 61], "is_day": [1, 1],
      "wind_speed_10m": [9.2, 10], "wind_direction_10m": [310, 300], "visibility": [null, 8000],
      "cloud_cover": [0, 80], "pressure_msl": [1026.3, 1025]}}
    """.utf8)

    @Test func readsTheHourNearestTheAirportsClock() throws {
        let weather = try OpenMeteoWeatherSource.decode(Self.reply, at: Self.date("2026-12-20T11:20:00Z"),
                                                        now: Self.date("2026-12-14T00:00:00Z"))
        #expect(weather.temperature == -2.4)
        #expect(weather.visibility == nil)
        #expect(weather.symbol == "sun.max.fill")
        #expect(weather.isForecast)
    }

    @Test func anHourThatHasPassedThereIsNotAForecast() throws {
        // 11:20 at the airport is 16:20 GMT.
        let time = Self.date("2026-12-20T11:20:00Z")
        let before = try OpenMeteoWeatherSource.decode(Self.reply, at: time, now: Self.date("2026-12-20T16:00:00Z"))
        let after = try OpenMeteoWeatherSource.decode(Self.reply, at: time, now: Self.date("2026-12-20T17:00:00Z"))
        #expect(before.isForecast)
        #expect(!after.isForecast)
    }

    @Test func readsTheWeekAndLeavesOutDaysWithGaps() throws {
        let reply = Data("""
        {"daily": {"time": ["2026-12-14", "2026-12-15"], "weather_code": [61, null],
          "temperature_2m_max": [8.4, 9], "temperature_2m_min": [1.6, 2]}}
        """.utf8)
        let week = try OpenMeteoWeatherSource.decodeWeek(reply)
        #expect(week == [DayForecast(date: Self.date("2026-12-14T00:00:00Z"), code: 61, high: 8.4, low: 1.6)])
    }

    @Test func picturesFollowDayAndNight() {
        var weather = Weather(temperature: 0, feelsLike: 0, code: 80, isDay: false, windDirection: 0, windSpeed: 0,
                              cloudCover: 0, pressure: 1_000, isForecast: true)
        #expect(weather.symbol == "cloud.moon.rain.fill")
        weather.code = 66
        #expect(weather.symbol == "cloud.sleet.fill")
        weather.code = 1234
        #expect(weather.symbol == "questionmark")
    }

    @Test func aFlightFarAheadHasNoForecastYet() async {
        let tracker = WeatherTracker.sample()
        let spot = await tracker.weather(at: "LHR", end: .departure, time: .now.addingTimeInterval(20 * 86_400))
        #expect(spot?.report == .notYet)
    }

    @Test func anAirportWithNoPositionIsLeftOffTheMap() async {
        let tracker = WeatherTracker.sample()
        #expect(await tracker.weather(at: "XXX", end: .arrival, time: .now) == nil)
    }
}
