import Appwrite
import AppwriteModels
import Foundation

/// The passes in the account's rows of the `tickets` table. Each row can only be read by its owner.
struct AppwritePassRemote: PassRemote {
    private let account: Appwrite.Account
    private let tables: TablesDB

    init(client: Client) {
        account = Appwrite.Account(client)
        tables = TablesDB(client)
    }

    func accountID() async throws -> String {
        try await account.get().id
    }

    func save(_ pass: Pass, ownerID: String) async throws {
        let owner = Role.user(ownerID)
        _ = try await tables.upsertRow(
            databaseId: AppwriteConfig.databaseID, tableId: AppwriteConfig.ticketsTableID,
            rowId: pass.id.uuidString.lowercased(), data: PassRow.data(for: pass),
            permissions: [Permission.read(owner), Permission.update(owner), Permission.delete(owner)]
        )
    }

    func passes() async throws -> [Pass] {
        let page = 100
        var passes: [Pass] = []
        var cursor: String?
        repeat {
            var queries = [Query.limit(page)]
            if let cursor { queries.append(Query.cursorAfter(cursor)) }
            let rows = try await tables.listRows(
                databaseId: AppwriteConfig.databaseID, tableId: AppwriteConfig.ticketsTableID,
                queries: queries, nestedType: PassRow.self
            ).rows
            passes += rows.compactMap { $0.data.pass(id: $0.id) }
            cursor = rows.count == page ? rows.last?.id : nil
        } while cursor != nil
        return passes
    }

    func delete(_ id: Pass.ID) async throws {
        do {
            _ = try await tables.deleteRow(
                databaseId: AppwriteConfig.databaseID, tableId: AppwriteConfig.ticketsTableID,
                rowId: id.uuidString.lowercased()
            )
        } catch let error as AppwriteError where error.code == 404 {
            // Never uploaded, or already gone.
        }
    }
}
