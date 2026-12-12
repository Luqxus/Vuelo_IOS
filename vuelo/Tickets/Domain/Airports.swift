import Foundation

nonisolated struct Airport: Sendable {
    let code: String
    let lat: Double
    let lon: Double
    let zone: String
    let city: String
}

/// The short built-in list from the Android app. The full downloaded list is not ported yet.
nonisolated enum Airports {
    static func find(_ code: String) -> Airport? { byCode[code.trimmingCharacters(in: .whitespaces).uppercased()] }

    static func zone(of code: String) -> TimeZone {
        find(code).flatMap { TimeZone(identifier: $0.zone) } ?? .gmt
    }

    private static let byCode = Dictionary(uniqueKeysWithValues: all.map { ($0.code, $0) })
    private static let all: [Airport] = [
        Airport(code: "SYD", lat: -33.94, lon: 151.18, zone: "Australia/Sydney", city: "Sydney"),
        Airport(code: "MEL", lat: -37.67, lon: 144.84, zone: "Australia/Melbourne", city: "Melbourne"),
        Airport(code: "BNE", lat: -27.38, lon: 153.12, zone: "Australia/Brisbane", city: "Brisbane"),
        Airport(code: "PER", lat: -31.94, lon: 115.97, zone: "Australia/Perth", city: "Perth"),
        Airport(code: "AKL", lat: -37.01, lon: 174.79, zone: "Pacific/Auckland", city: "Auckland"),
        Airport(code: "NRT", lat: 35.77, lon: 140.39, zone: "Asia/Tokyo", city: "Tokyo"),
        Airport(code: "HND", lat: 35.55, lon: 139.78, zone: "Asia/Tokyo", city: "Tokyo"),
        Airport(code: "KIX", lat: 34.43, lon: 135.24, zone: "Asia/Tokyo", city: "Osaka"),
        Airport(code: "ICN", lat: 37.46, lon: 126.44, zone: "Asia/Seoul", city: "Seoul"),
        Airport(code: "PEK", lat: 40.08, lon: 116.58, zone: "Asia/Shanghai", city: "Beijing"),
        Airport(code: "PVG", lat: 31.14, lon: 121.81, zone: "Asia/Shanghai", city: "Shanghai"),
        Airport(code: "HKG", lat: 22.31, lon: 113.91, zone: "Asia/Hong_Kong", city: "Hong Kong"),
        Airport(code: "SIN", lat: 1.36, lon: 103.99, zone: "Asia/Singapore", city: "Singapore"),
        Airport(code: "BKK", lat: 13.69, lon: 100.75, zone: "Asia/Bangkok", city: "Bangkok"),
        Airport(code: "KUL", lat: 2.74, lon: 101.70, zone: "Asia/Kuala_Lumpur", city: "Kuala Lumpur"),
        Airport(code: "CGK", lat: -6.13, lon: 106.66, zone: "Asia/Jakarta", city: "Jakarta"),
        Airport(code: "MNL", lat: 14.51, lon: 121.02, zone: "Asia/Manila", city: "Manila"),
        Airport(code: "DEL", lat: 28.56, lon: 77.10, zone: "Asia/Kolkata", city: "Delhi"),
        Airport(code: "BOM", lat: 19.09, lon: 72.87, zone: "Asia/Kolkata", city: "Mumbai"),
        Airport(code: "DXB", lat: 25.25, lon: 55.36, zone: "Asia/Dubai", city: "Dubai"),
        Airport(code: "DOH", lat: 25.27, lon: 51.61, zone: "Asia/Qatar", city: "Doha"),
        Airport(code: "AUH", lat: 24.43, lon: 54.65, zone: "Asia/Dubai", city: "Abu Dhabi"),
        Airport(code: "IST", lat: 41.26, lon: 28.74, zone: "Europe/Istanbul", city: "Istanbul"),
        Airport(code: "LHR", lat: 51.47, lon: -0.45, zone: "Europe/London", city: "London"),
        Airport(code: "CDG", lat: 49.01, lon: 2.55, zone: "Europe/Paris", city: "Paris"),
        Airport(code: "AMS", lat: 52.31, lon: 4.76, zone: "Europe/Amsterdam", city: "Amsterdam"),
        Airport(code: "FRA", lat: 50.04, lon: 8.56, zone: "Europe/Berlin", city: "Frankfurt"),
        Airport(code: "MAD", lat: 40.47, lon: -3.56, zone: "Europe/Madrid", city: "Madrid"),
        Airport(code: "FCO", lat: 41.80, lon: 12.25, zone: "Europe/Rome", city: "Rome"),
        Airport(code: "ZRH", lat: 47.46, lon: 8.55, zone: "Europe/Zurich", city: "Zurich"),
        Airport(code: "JFK", lat: 40.64, lon: -73.78, zone: "America/New_York", city: "New York"),
        Airport(code: "EWR", lat: 40.69, lon: -74.17, zone: "America/New_York", city: "Newark"),
        Airport(code: "BOS", lat: 42.36, lon: -71.01, zone: "America/New_York", city: "Boston"),
        Airport(code: "ATL", lat: 33.64, lon: -84.43, zone: "America/New_York", city: "Atlanta"),
        Airport(code: "ORD", lat: 41.98, lon: -87.91, zone: "America/Chicago", city: "Chicago"),
        Airport(code: "DFW", lat: 32.90, lon: -97.04, zone: "America/Chicago", city: "Dallas"),
        Airport(code: "DEN", lat: 39.86, lon: -104.67, zone: "America/Denver", city: "Denver"),
        Airport(code: "LAX", lat: 33.94, lon: -118.41, zone: "America/Los_Angeles", city: "Los Angeles"),
        Airport(code: "SFO", lat: 37.62, lon: -122.38, zone: "America/Los_Angeles", city: "San Francisco"),
        Airport(code: "SEA", lat: 47.45, lon: -122.31, zone: "America/Los_Angeles", city: "Seattle"),
        Airport(code: "YYZ", lat: 43.68, lon: -79.63, zone: "America/Toronto", city: "Toronto"),
        Airport(code: "YVR", lat: 49.19, lon: -123.18, zone: "America/Vancouver", city: "Vancouver"),
        Airport(code: "MEX", lat: 19.44, lon: -99.07, zone: "America/Mexico_City", city: "Mexico City"),
        Airport(code: "GRU", lat: -23.43, lon: -46.47, zone: "America/Sao_Paulo", city: "São Paulo"),
        Airport(code: "JNB", lat: -26.14, lon: 28.25, zone: "Africa/Johannesburg", city: "Johannesburg"),
        Airport(code: "HLA", lat: -25.94, lon: 27.93, zone: "Africa/Johannesburg", city: "Johannesburg"),
        Airport(code: "DUR", lat: -29.61, lon: 31.12, zone: "Africa/Johannesburg", city: "Durban"),
        Airport(code: "PLZ", lat: -33.98, lon: 25.62, zone: "Africa/Johannesburg", city: "Gqeberha"),
        Airport(code: "ELS", lat: -33.04, lon: 27.83, zone: "Africa/Johannesburg", city: "East London"),
        Airport(code: "GRJ", lat: -34.00, lon: 22.38, zone: "Africa/Johannesburg", city: "George"),
        Airport(code: "BFN", lat: -29.09, lon: 26.30, zone: "Africa/Johannesburg", city: "Bloemfontein"),
        Airport(code: "CPT", lat: -33.97, lon: 18.60, zone: "Africa/Johannesburg", city: "Cape Town"),
        Airport(code: "CAI", lat: 30.12, lon: 31.41, zone: "Africa/Cairo", city: "Cairo"),
        Airport(code: "NBO", lat: -1.32, lon: 36.93, zone: "Africa/Nairobi", city: "Nairobi"),
        Airport(code: "LOS", lat: 6.58, lon: 3.32, zone: "Africa/Lagos", city: "Lagos"),
        Airport(code: "ADD", lat: 8.98, lon: 38.80, zone: "Africa/Addis_Ababa", city: "Addis Ababa"),
    ]
}
