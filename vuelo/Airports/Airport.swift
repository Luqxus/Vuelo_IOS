import Foundation

nonisolated struct Airport: Equatable, Sendable {
    var code: String
    var name: String
    /// Two-letter country code.
    var country: String
    var latitude: Double?
    var longitude: Double?
}

/// One changed row of the server's list.
nonisolated struct AirportChange: Sendable {
    var airport: Airport
    /// False once the airport has been switched off.
    var isActive: Bool
    /// The server's own text for when the row last changed; the next refresh starts from the latest.
    var updatedAt: String
    var rowID: String
}

/// The server's list of airports.
protocol AirportRemote {
    static var pageSize: Int { get }

    /// Rows changed at or after `since` (all of them when nil), oldest first, starting after the row `after`.
    ///
    /// - Parameters:
    ///   - since: The time of the last change already known, or nil for every row.
    ///   - after: The ID of the last row of the page before, or nil for the first page.
    /// - Returns: One page of changes.
    func changes(since: String?, after: String?) async throws -> [AirportChange]
}
