import Foundation

/// Names for the codes on a pass. Only common ones; anything else is shown as its code or typed in.
nonisolated enum FlightDirectory {
    /// Finds an airport among those built into the app.
    ///
    /// - Parameter code: The airport's IATA code.
    /// - Returns: Its city and name, or nil if it isn't there.
    static func airport(_ code: String) -> (city: String, name: String)? {
        airports[code]
    }

    /// Finds an airline's name.
    ///
    /// - Parameter code: The airline's two-letter code.
    /// - Returns: The name, or the code itself if it isn't known.
    static func airline(_ code: String) -> String {
        airlines[code] ?? code
    }

    private static let airports: [String: (city: String, name: String)] = [
        "JNB": ("Johannesburg", "O. R. Tambo"), "HLA": ("Johannesburg", "Lanseria"),
        "CPT": ("Cape Town", "Cape Town"), "DUR": ("Durban", "King Shaka"), "PLZ": ("Gqeberha", "Chief Dawid Stuurman"),
        "ELS": ("East London", "King Phalo"), "GRJ": ("George", "George"), "BFN": ("Bloemfontein", "Bram Fischer"),
        "MQP": ("Mbombela", "Kruger Mpumalanga"), "WDH": ("Windhoek", "Hosea Kutako"), "GBE": ("Gaborone", "Sir Seretse Khama"),
        "HRE": ("Harare", "Robert Gabriel Mugabe"), "VFA": ("Victoria Falls", "Victoria Falls"),
        "MPM": ("Maputo", "Maputo"), "NBO": ("Nairobi", "Jomo Kenyatta"), "ADD": ("Addis Ababa", "Bole"),
        "LOS": ("Lagos", "Murtala Muhammed"), "ACC": ("Accra", "Kotoka"), "CAI": ("Cairo", "Cairo"),
        "MRU": ("Mauritius", "Sir Seewoosagur Ramgoolam"),
        "DXB": ("Dubai", "Dubai"), "DOH": ("Doha", "Hamad"), "IST": ("Istanbul", "Istanbul"),
        "LHR": ("London", "Heathrow"), "LGW": ("London", "Gatwick"), "STN": ("London", "Stansted"),
        "MAN": ("Manchester", "Manchester"), "EDI": ("Edinburgh", "Edinburgh"), "DUB": ("Dublin", "Dublin"),
        "CDG": ("Paris", "Charles de Gaulle"), "ORY": ("Paris", "Orly"), "AMS": ("Amsterdam", "Schiphol"),
        "FRA": ("Frankfurt", "Frankfurt"), "MUC": ("Munich", "Munich"), "ZRH": ("Zurich", "Zurich"),
        "MAD": ("Madrid", "Barajas"), "BCN": ("Barcelona", "El Prat"), "LIS": ("Lisbon", "Humberto Delgado"),
        "FCO": ("Rome", "Fiumicino"), "AAL": ("Aalborg", "Aalborg"), "CPH": ("Copenhagen", "Kastrup"),
        "JFK": ("New York", "John F. Kennedy"), "EWR": ("New York", "Newark"), "BOS": ("Boston", "Logan"),
        "IAD": ("Washington", "Dulles"), "ATL": ("Atlanta", "Hartsfield-Jackson"), "ORD": ("Chicago", "O'Hare"),
        "MIA": ("Miami", "Miami"), "MEM": ("Memphis", "Memphis"), "LAX": ("Los Angeles", "Los Angeles"), "SFO": ("San Francisco", "San Francisco"),
        "YYZ": ("Toronto", "Pearson"), "YVR": ("Vancouver", "Vancouver"), "GRU": ("São Paulo", "Guarulhos"),
        "SIN": ("Singapore", "Changi"), "HKG": ("Hong Kong", "Hong Kong"), "BKK": ("Bangkok", "Suvarnabhumi"),
        "HND": ("Tokyo", "Haneda"), "NRT": ("Tokyo", "Narita"), "DEL": ("Delhi", "Indira Gandhi"),
        "BOM": ("Mumbai", "Chhatrapati Shivaji"), "SYD": ("Sydney", "Kingsford Smith"), "PER": ("Perth", "Perth"),
    ]

    private static let airlines = [
        "VL": "Vuelo Air", "FA": "FlySafair", "SA": "South African Airways", "4Z": "Airlink", "MN": "Kulula",
        "BA": "British Airways", "VS": "Virgin Atlantic", "EK": "Emirates", "QR": "Qatar Airways", "ET": "Ethiopian",
        "KQ": "Kenya Airways", "TK": "Turkish Airlines", "LH": "Lufthansa", "LX": "Swiss", "AF": "Air France",
        "KL": "KLM", "FR": "Ryanair", "U2": "easyJet", "AA": "American Airlines", "DL": "Delta", "UA": "United",
        "AC": "Air Canada", "SQ": "Singapore Airlines", "CX": "Cathay Pacific", "QF": "Qantas",
    ]
}
