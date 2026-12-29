import Foundation

/// Where the backend is. The IDs come from `Appwrite.local.json`, which is not in the repository: `make run`
/// and the other build commands write it from `.env`, or from the build service's secrets. See `docs/secrets.md`.
///
/// Anyone with the app can read them, so never put an Appwrite API key there.
/// Without the file the app runs on a placeholder that accepts any sign in.
enum AppwriteConfig {
    private static let ids = load(Bundle.main.url(forResource: "Appwrite.local", withExtension: "json"))

    /// From the console's project settings, e.g. "https://fra.cloud.appwrite.io/v1".
    static let endpoint = ids["endpoint"] ?? ""
    static let projectID = ids["projectID"] ?? ""
    /// Where passes are synced: the `Tickets` table. See `docs/appwrite.md`.
    static let databaseID = ids["databaseID"] ?? ""
    static let ticketsTableID = ids["ticketsTableID"] ?? ""
    /// The airport list the app keeps a copy of.
    static let airportsTableID = ids["airportsTableID"] ?? ""
    /// The function that looks flights up. See `functions/flight-status`.
    static let flightStatusFunctionID = "flight-status"
    /// The web page where a password reset finishes. Reset emails can't be sent without one.
    static let recoveryURL = ""

    static var isConfigured: Bool { !endpoint.isEmpty && !projectID.isEmpty }

    /// Reads the IDs from a file.
    ///
    /// - Parameter file: The file, or nil if the app was built without one.
    /// - Returns: The IDs by name, or none if the file is missing or can't be read.
    static func load(_ file: URL?) -> [String: String] {
        guard let file, let data = try? Data(contentsOf: file) else { return [:] }
        return (try? JSONDecoder().decode([String: String].self, from: data)) ?? [:]
    }
}
