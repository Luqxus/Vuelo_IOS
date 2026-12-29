import Foundation

/// The weather at an airport at one hour.
nonisolated struct Weather: Equatable, Sendable {
    /// In °C.
    var temperature: Double
    var feelsLike: Double
    /// The WMO weather code.
    var code: Int
    var isDay: Bool
    /// In degrees from north, where the wind comes from.
    var windDirection: Int
    /// In knots.
    var windSpeed: Double
    /// In metres; not kept for every past hour.
    var visibility: Double?
    /// Percentage of the sky.
    var cloudCover: Int
    /// In hPa, at sea level.
    var pressure: Double
    /// True while the hour asked about is still to come.
    var isForecast: Bool

    /// The SF Symbol for the weather, the set Apple's Weather app draws from.
    var symbol: String { Self.symbol(code: code, isDay: isDay) }

    /// Picks the picture for a kind of weather.
    ///
    /// - Parameters:
    ///   - code: The WMO weather code.
    ///   - isDay: Whether the sun is up.
    /// - Returns: The name of an SF Symbol.
    static func symbol(code: Int, isDay: Bool) -> String {
        switch code {
        case 0: isDay ? "sun.max.fill" : "moon.stars.fill"
        case 1, 2: isDay ? "cloud.sun.fill" : "cloud.moon.fill"
        case 3: "cloud.fill"
        case 45, 48: "cloud.fog.fill"
        case 51, 53, 55, 61: "cloud.drizzle.fill"
        case 63, 81: "cloud.rain.fill"
        case 65, 82: "cloud.heavyrain.fill"
        case 80: isDay ? "cloud.sun.rain.fill" : "cloud.moon.rain.fill"
        case 56, 57, 66, 67: "cloud.sleet.fill"
        case 71, 73, 75, 77, 85, 86: "cloud.snow.fill"
        case 95, 96, 99: "cloud.bolt.rain.fill"
        default: "questionmark"
        }
    }

    var summary: LocalizedStringResource {
        switch code {
        case 0: "Clear"
        case 1: "Mostly clear"
        case 2: "Partly cloudy"
        case 3: "Overcast"
        case 45, 48: "Fog"
        case 51, 53, 55: "Drizzle"
        case 56, 57, 66, 67: "Freezing rain"
        case 61: "Light rain"
        case 63: "Rain"
        case 65: "Heavy rain"
        case 71, 73, 75, 77: "Snow"
        case 80, 81, 82: "Rain showers"
        case 85, 86: "Snow showers"
        case 95, 96, 99: "Thunderstorm"
        default: "No data"
        }
    }
}

/// One day of the outlook at an airport.
nonisolated struct DayForecast: Equatable, Sendable, Identifiable {
    /// Midnight GMT of the airport's own date.
    var date: Date
    /// The WMO weather code.
    var code: Int
    /// In °C.
    var high: Double
    var low: Double

    var id: Date { date }
    var symbol: String { Weather.symbol(code: code, isDay: true) }
}

/// Where the weather comes from. `time` is the airport's own clock, kept as GMT like the times on a pass.
protocol WeatherSource {
    /// Fetches the weather at a place and time.
    ///
    /// - Parameters:
    ///   - latitude: The place's latitude.
    ///   - longitude: Its longitude.
    ///   - time: The hour wanted, on the place's own clock kept as GMT.
    ///   - now: The current time, which tells a forecast from the past.
    /// - Returns: The weather.
    func weather(latitude: Double, longitude: Double, at time: Date, now: Date) async throws -> Weather

    /// Fetches the days ahead.
    ///
    /// - Parameters:
    ///   - latitude: The place's latitude.
    ///   - longitude: Its longitude.
    /// - Returns: Seven days, from today at that place.
    func week(latitude: Double, longitude: Double) async throws -> [DayForecast]
}

nonisolated enum WeatherError: Error { case unavailable }

struct NoWeatherSource: WeatherSource {
    /// Always fails, as there is nowhere to ask.
    ///
    /// - Parameters:
    ///   - latitude: Not used.
    ///   - longitude: Not used.
    /// - Returns: Never returns.
    func week(latitude: Double, longitude: Double) async throws -> [DayForecast] {
        throw WeatherError.unavailable
    }

    /// Always fails, as there is nowhere to ask.
    ///
    /// - Parameters:
    ///   - latitude: Not used.
    ///   - longitude: Not used.
    ///   - time: Not used.
    ///   - now: Not used.
    /// - Returns: Never returns.
    func weather(latitude: Double, longitude: Double, at time: Date, now: Date) async throws -> Weather {
        throw WeatherError.unavailable
    }
}

/// Open-Meteo's forecast, which also holds the last three months. No key; free for non-commercial use.
struct OpenMeteoWeatherSource: WeatherSource {
    /// Fetches the weather from Open-Meteo.
    ///
    /// - Parameters:
    ///   - latitude: The place's latitude.
    ///   - longitude: Its longitude.
    ///   - time: The hour wanted, on the place's own clock kept as GMT.
    ///   - now: The current time, which tells a forecast from the past.
    /// - Returns: The weather.
    func weather(latitude: Double, longitude: Double, at time: Date, now: Date) async throws -> Weather {
        let (data, response) = try await URLSession.shared.data(from: Self.url(latitude: latitude, longitude: longitude, at: time))
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw WeatherError.unavailable }
        return try Self.decode(data, at: time, now: now)
    }

    /// Fetches the days ahead from Open-Meteo.
    ///
    /// - Parameters:
    ///   - latitude: The place's latitude.
    ///   - longitude: Its longitude.
    /// - Returns: Seven days, from today at that place.
    func week(latitude: Double, longitude: Double) async throws -> [DayForecast] {
        let (data, response) = try await URLSession.shared.data(from: Self.weekURL(latitude: latitude, longitude: longitude))
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw WeatherError.unavailable }
        return try Self.decodeWeek(data)
    }

    /// Builds the address to ask for the days ahead.
    ///
    /// - Parameters:
    ///   - latitude: The place's latitude.
    ///   - longitude: Its longitude.
    /// - Returns: The address.
    nonisolated static func weekURL(latitude: Double, longitude: Double) -> URL {
        var url = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        url.queryItems = [
            URLQueryItem(name: "daily", value: "weather_code,temperature_2m_max,temperature_2m_min"),
            URLQueryItem(name: "forecast_days", value: "7"),
            URLQueryItem(name: "latitude", value: String(latitude)),
            URLQueryItem(name: "longitude", value: String(longitude)),
            URLQueryItem(name: "timezone", value: "auto"),
        ]
        return url.url!
    }

    /// Reads Open-Meteo's answer about the days ahead.
    ///
    /// - Parameter data: The answer, as JSON.
    /// - Returns: The days. One with a reading missing is left out.
    nonisolated static func decodeWeek(_ data: Data) throws -> [DayForecast] {
        struct Response: Decodable {
            struct Daily: Decodable {
                var time: [String]
                var weather_code: [Int?]
                var temperature_2m_max, temperature_2m_min: [Double?]
            }
            var daily: Daily
        }
        let days = try JSONDecoder().decode(Response.self, from: data).daily
        let format = Date.ISO8601FormatStyle().year().month().day()
        // A day with a reading missing is left out.
        return days.time.enumerated().compactMap { index, text in
            guard index < min(days.weather_code.count, days.temperature_2m_max.count, days.temperature_2m_min.count),
                  let date = try? format.parse(text), let code = days.weather_code[index],
                  let high = days.temperature_2m_max[index], let low = days.temperature_2m_min[index]
            else { return nil }
            return DayForecast(date: date, code: code, high: high, low: low)
        }
    }

    /// Builds the address to ask for one day's weather, hour by hour.
    ///
    /// - Parameters:
    ///   - latitude: The place's latitude.
    ///   - longitude: Its longitude.
    ///   - time: A time on that day, on the place's own clock kept as GMT.
    /// - Returns: The address.
    nonisolated static func url(latitude: Double, longitude: Double, at time: Date) -> URL {
        let day = time.formatted(.iso8601.year().month().day())
        var url = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        url.queryItems = [
            "latitude": String(latitude),
            "longitude": String(longitude),
            "hourly": "temperature_2m,apparent_temperature,weather_code,is_day,wind_speed_10m,wind_direction_10m,visibility,cloud_cover,pressure_msl",
            "wind_speed_unit": "kn",
            // Hours come back on the airport's own clock.
            "timezone": "auto",
            "start_date": day,
            "end_date": day,
        ].sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
        return url.url!
    }

    /// Finds the hour wanted in Open-Meteo's answer.
    ///
    /// - Parameters:
    ///   - data: The answer, as JSON.
    ///   - time: The hour wanted, on the place's own clock kept as GMT.
    ///   - now: The current time, which tells a forecast from the past.
    /// - Returns: The weather at that hour.
    nonisolated static func decode(_ data: Data, at time: Date, now: Date) throws -> Weather {
        struct Response: Decodable {
            struct Hourly: Decodable {
                var time: [String]
                var temperature_2m, apparent_temperature, wind_speed_10m, pressure_msl, visibility: [Double?]
                var weather_code, is_day, wind_direction_10m, cloud_cover: [Int?]
            }
            var utc_offset_seconds: Int
            var hourly: Hourly
        }
        let response = try JSONDecoder().decode(Response.self, from: data)
        let hours = response.hourly
        let format = Date.ISO8601FormatStyle().year().month().day().dateTimeSeparator(.standard).time(includingFractionalSeconds: false)
        let distances = hours.time.enumerated().compactMap { index, text -> (index: Int, distance: TimeInterval)? in
            guard let hour = try? format.parse(text + ":00") else { return nil }
            return (index, abs(hour.timeIntervalSince(time)))
        }
        guard let index = distances.min(by: { $0.distance < $1.distance })?.index,
              let temperature = hours.temperature_2m[index], let feelsLike = hours.apparent_temperature[index],
              let code = hours.weather_code[index], let isDay = hours.is_day[index],
              let speed = hours.wind_speed_10m[index], let direction = hours.wind_direction_10m[index],
              let cloud = hours.cloud_cover[index], let pressure = hours.pressure_msl[index]
        else { throw WeatherError.unavailable }
        let instant = time.addingTimeInterval(-TimeInterval(response.utc_offset_seconds))
        return Weather(temperature: temperature, feelsLike: feelsLike, code: code, isDay: isDay == 1,
                       windDirection: direction, windSpeed: speed, visibility: hours.visibility[index],
                       cloudCover: cloud, pressure: pressure, isForecast: instant > now)
    }
}

/// One end of a flight, with the weather there when you leave or land.
nonisolated struct AirportWeather: Equatable, Identifiable {
    enum End: String { case departure, arrival }

    enum Report: Equatable {
        case known(Weather)
        /// Further ahead than forecasts reach.
        case notYet
        case unavailable
    }

    var end: End
    var airport: Airport
    /// Take-off or landing, on the airport's own clock.
    var time: Date
    var report: Report
    /// The coming days, kept for the destination only.
    var week: [DayForecast] = []

    var id: End { end }

    var weather: Weather? {
        if case .known(let weather) = report { weather } else { nil }
    }
}

/// Finds airports and their weather, remembering answers for a while.
final class WeatherTracker {
    private let source: any WeatherSource
    private let locate: (String) -> Airport?
    private let now: () -> Date
    private var cache: [String: (weather: Weather, at: Date)] = [:]
    private var weeks: [String: (days: [DayForecast], at: Date)] = [:]

    init(source: any WeatherSource = NoWeatherSource(), locate: @escaping (String) -> Airport? = { _ in nil },
         now: @escaping () -> Date = Date.init) {
        self.source = source
        self.locate = locate
        self.now = now
    }

    /// Finds the weather at one end of a flight.
    ///
    /// - Parameters:
    ///   - code: The airport's code.
    ///   - end: Whether the flight leaves from there or lands there.
    ///   - time: When it does, on the airport's clock.
    /// - Returns: The airport and its weather, or nil when its position isn't known, so there is nowhere to put it on a
    ///   map.
    func weather(at code: String, end: AirportWeather.End, time: Date) async -> AirportWeather? {
        guard let airport = locate(code), let latitude = airport.latitude, let longitude = airport.longitude else { return nil }
        let week = end == .arrival ? await week(at: code, latitude: latitude, longitude: longitude) : []

        /// Puts the airport together with a report.
        ///
        /// - Parameter report: The weather, or why there is none.
        /// - Returns: What to show on the map.
        func spot(_ report: AirportWeather.Report) -> AirportWeather {
            AirportWeather(end: end, airport: airport, time: time, report: report, week: week)
        }
        // The airport's clock can be most of a day from ours, so these limits stay inside the source's.
        let ahead = time.timeIntervalSince(now())
        if ahead > 14 * 86_400 { return spot(.notYet) }
        if ahead < -90 * 86_400 { return spot(.unavailable) }
        let key = "\(code) \(time.timeIntervalSince1970)"
        if let entry = cache[key], now().timeIntervalSince(entry.at) < 1_800 { return spot(.known(entry.weather)) }
        do {
            let weather = try await source.weather(latitude: latitude, longitude: longitude, at: time, now: now())
            cache[key] = (weather, now())
            return spot(.known(weather))
        } catch {
            return spot(.unavailable)
        }
    }

    /// Finds the days ahead at an airport.
    ///
    /// - Parameters:
    ///   - code: The airport's code.
    ///   - latitude: Its latitude.
    ///   - longitude: Its longitude.
    /// - Returns: The days, or none when there is no outlook to show.
    private func week(at code: String, latitude: Double, longitude: Double) async -> [DayForecast] {
        if let entry = weeks[code], now().timeIntervalSince(entry.at) < 1_800 { return entry.days }
        guard let days = try? await source.week(latitude: latitude, longitude: longitude) else { return [] }
        weeks[code] = (days, now())
        return days
    }
}

#if DEBUG
/// Made-up weather, for previews and UI tests.
struct SampleWeatherSource: WeatherSource {
    /// Gives a made-up week, with a different sky each day.
    ///
    /// - Parameters:
    ///   - latitude: Not used.
    ///   - longitude: Not used.
    /// - Returns: Seven days from today.
    func week(latitude: Double, longitude: Double) async throws -> [DayForecast] {
        let today = Date(timeIntervalSince1970: (Date.now.timeIntervalSince1970 / 86_400).rounded(.down) * 86_400)
        return [0, 1, 3, 61, 71, 2, 95].enumerated().map { offset, code in
            DayForecast(date: today.addingTimeInterval(Double(offset) * 86_400), code: code,
                        high: Double(8 - offset), low: Double(-2 - offset))
        }
    }

    /// Gives made-up weather: rain in the north and a clear, cold day elsewhere.
    ///
    /// - Parameters:
    ///   - latitude: Decides which of the two.
    ///   - longitude: Not used.
    ///   - time: Not used.
    ///   - now: Not used.
    /// - Returns: The made-up weather.
    func weather(latitude: Double, longitude: Double, at time: Date, now: Date) async throws -> Weather {
        latitude > 45
            ? Weather(temperature: 9, feelsLike: 6, code: 61, isDay: true, windDirection: 240, windSpeed: 14,
                      visibility: 8_000, cloudCover: 90, pressure: 1_009, isForecast: false)
            : Weather(temperature: -2, feelsLike: -6, code: 0, isDay: true, windDirection: 310, windSpeed: 9,
                      visibility: 16_000, cloudCover: 0, pressure: 1_026, isForecast: true)
    }
}

extension WeatherTracker {
    /// Makes a tracker with made-up weather at two airports, London Heathrow and New York JFK.
    ///
    /// - Returns: The tracker.
    static func sample() -> WeatherTracker {
        let airports = [
            "LHR": Airport(code: "LHR", name: "London Heathrow", country: "GB", latitude: 51.47, longitude: -0.45),
            "JFK": Airport(code: "JFK", name: "New York JFK", country: "US", latitude: 40.64, longitude: -73.78),
        ]
        return WeatherTracker(source: SampleWeatherSource(), locate: { airports[$0] })
    }
}
#endif
