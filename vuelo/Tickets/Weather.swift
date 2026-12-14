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

    /// The picture in the asset catalogue's Weather folder.
    var icon: String {
        let night = isDay ? "" : "Night"
        let name = switch code {
        case 0: "Sun"
        case 1: "LightCloud"
        case 2: "PartlyCloud"
        case 3: "Cloud"
        case 45, 48: "Fog"
        case 51, 53, 55, 61: "LightRain"
        case 63, 65, 81, 82: "Rain"
        case 80: isDay ? "LightRainSun" : "lightRainSun"
        case 56, 57, 66, 67: "Sleet"
        case 71, 73, 75, 77: "Snow"
        case 85, 86: "SnowSun"
        case 95, 96, 99: "RainThunder"
        default: "NoData"
        }
        // Sleet has one picture for day and night.
        return "Weather/" + name + (name == "Sleet" || name == "NoData" ? "" : night)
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

/// Where the weather comes from. `time` is the airport's own clock, kept as GMT like the times on a pass.
protocol WeatherSource {
    func weather(latitude: Double, longitude: Double, at time: Date, now: Date) async throws -> Weather
}

nonisolated enum WeatherError: Error { case unavailable }

struct NoWeatherSource: WeatherSource {
    func weather(latitude: Double, longitude: Double, at time: Date, now: Date) async throws -> Weather {
        throw WeatherError.unavailable
    }
}

/// Open-Meteo's forecast, which also holds the last three months. No key; free for non-commercial use.
struct OpenMeteoWeatherSource: WeatherSource {
    func weather(latitude: Double, longitude: Double, at time: Date, now: Date) async throws -> Weather {
        let (data, response) = try await URLSession.shared.data(from: Self.url(latitude: latitude, longitude: longitude, at: time))
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw WeatherError.unavailable }
        return try Self.decode(data, at: time, now: now)
    }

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

    init(source: any WeatherSource = NoWeatherSource(), locate: @escaping (String) -> Airport? = { _ in nil },
         now: @escaping () -> Date = Date.init) {
        self.source = source
        self.locate = locate
        self.now = now
    }

    /// Nil when the airport's position isn't known, so there is nowhere to put it on a map.
    func weather(at code: String, end: AirportWeather.End, time: Date) async -> AirportWeather? {
        guard let airport = locate(code), let latitude = airport.latitude, let longitude = airport.longitude else { return nil }
        func spot(_ report: AirportWeather.Report) -> AirportWeather {
            AirportWeather(end: end, airport: airport, time: time, report: report)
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
}

#if DEBUG
/// Made-up weather, for previews and UI tests.
struct SampleWeatherSource: WeatherSource {
    func weather(latitude: Double, longitude: Double, at time: Date, now: Date) async throws -> Weather {
        latitude > 45
            ? Weather(temperature: 9, feelsLike: 6, code: 61, isDay: true, windDirection: 240, windSpeed: 14,
                      visibility: 8_000, cloudCover: 90, pressure: 1_009, isForecast: false)
            : Weather(temperature: -2, feelsLike: -6, code: 0, isDay: true, windDirection: 310, windSpeed: 9,
                      visibility: 16_000, cloudCover: 0, pressure: 1_026, isForecast: true)
    }
}

extension WeatherTracker {
    static func sample() -> WeatherTracker {
        let airports = [
            "LHR": Airport(code: "LHR", name: "London Heathrow", country: "GB", latitude: 51.47, longitude: -0.45),
            "JFK": Airport(code: "JFK", name: "New York JFK", country: "US", latitude: 40.64, longitude: -73.78),
        ]
        return WeatherTracker(source: SampleWeatherSource(), locate: { airports[$0] })
    }
}
#endif
