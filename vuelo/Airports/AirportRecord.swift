import Foundation
import SwiftData

/// An airport in the phone's database.
@Model
nonisolated final class AirportRecord {
    @Attribute(.unique) var code: String
    var name: String
    var country: String
    var latitude: Double?
    var longitude: Double?

    init(_ airport: Airport) {
        code = airport.code
        name = airport.name
        country = airport.country
        latitude = airport.latitude
        longitude = airport.longitude
    }

    var airport: Airport {
        Airport(code: code, name: name, country: country, latitude: latitude, longitude: longitude)
    }
}

/// Writes to the database away from the main thread; the list has thousands of rows.
@ModelActor
actor AirportWriter {
    /// Saves changes to the list: adds or replaces active airports, and removes the others.
    ///
    /// - Parameter changes: The changes, oldest first.
    func apply(_ changes: [AirportChange]) throws {
        for change in changes {
            let code = change.airport.code
            if change.isActive {
                // The code is unique, so this replaces what was there.
                modelContext.insert(AirportRecord(change.airport))
            } else {
                try modelContext.delete(model: AirportRecord.self, where: #Predicate { $0.code == code })
            }
        }
        try modelContext.save()
    }
}
