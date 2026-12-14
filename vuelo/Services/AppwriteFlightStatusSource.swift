import Appwrite
import AppwriteEnums
import AppwriteModels
import Foundation

/// Asks the `flight-status` function, which holds the AeroAPI key.
struct AppwriteFlightStatusSource: FlightStatusSource {
    private let functions: Functions

    init(client: Client) {
        functions = Functions(client)
    }

    func status(flight: String, from: String, to: String, date: String) async throws -> FlightStatus? {
        let body = try JSONEncoder().encode(["flight": flight, "from": from, "to": to, "date": date])
        let execution: AppwriteModels.Execution
        do {
            execution = try await functions.createExecution(
                functionId: AppwriteConfig.flightStatusFunctionID, body: String(decoding: body, as: UTF8.self),
                async: false, method: .pOST
            )
        } catch let error as AppwriteError where error.code == 404 || error.code == 401 {
            throw FlightStatusError.notSetUp
        }
        return try Self.decode(execution.responseBody, code: execution.responseStatusCode)
    }

    nonisolated static func decode(_ body: String, code: Int) throws -> FlightStatus? {
        guard code == 200 else {
            throw code == 403 || code == 501 ? FlightStatusError.notSetUp : .unavailable
        }
        struct Found: Decodable { let found: Bool }
        let data = Data(body.utf8)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard try decoder.decode(Found.self, from: data).found else { return nil }
        return try decoder.decode(FlightStatus.self, from: data)
    }
}
