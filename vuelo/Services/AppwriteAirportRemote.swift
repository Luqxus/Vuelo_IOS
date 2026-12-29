import Appwrite
import AppwriteModels
import Foundation

/// The `Airports` table, which anyone can read.
struct AppwriteAirportRemote: AirportRemote {
    static let pageSize = 1000

    private let tables: TablesDB

    init(client: Client) {
        tables = TablesDB(client)
    }

    /// Fetches one page of changed rows, oldest first.
    ///
    /// - Parameters:
    ///   - since: The time of the last change already known, or nil for every row.
    ///   - after: The ID of the last row of the page before, or nil for the first page.
    /// - Returns: The changes.
    func changes(since: String?, after: String?) async throws -> [AirportChange] {
        var queries = [Query.orderAsc("$updatedAt"), Query.limit(Self.pageSize)]
        if let since { queries.append(Query.greaterThanEqual("$updatedAt", value: since)) }
        if let after { queries.append(Query.cursorAfter(after)) }
        return try await tables.listRows(
            databaseId: AppwriteConfig.databaseID, tableId: AppwriteConfig.airportsTableID,
            queries: queries, total: false, nestedType: AirportRow.self
        ).rows.map { $0.data.change(rowID: $0.id, updatedAt: $0.updatedAt) }
    }
}

/// A row of the `Airports` table.
nonisolated struct AirportRow: Codable {
    var iata: String
    var name, country: String?
    var latitude, longitude: Double?
    /// Nil counts as on.
    var active: Bool?

    /// Turns the row into a change to the airport list.
    ///
    /// - Parameters:
    ///   - rowID: The row's ID.
    ///   - updatedAt: When the row last changed.
    /// - Returns: The change.
    func change(rowID: String, updatedAt: String) -> AirportChange {
        AirportChange(
            airport: Airport(code: iata, name: name ?? "", country: country ?? "",
                             latitude: latitude, longitude: longitude),
            isActive: active ?? true, updatedAt: updatedAt, rowID: rowID
        )
    }
}
