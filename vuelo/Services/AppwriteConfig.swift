/// Where the backend is. None of these are secrets: never put an Appwrite API key in the app.
///
/// While `endpoint` or `projectID` is empty the app runs on a placeholder that accepts any sign in.
/// See `docs/appwrite.md`.
enum AppwriteConfig {
    /// From the console's project settings, e.g. "https://fra.cloud.appwrite.io/v1".
    static let endpoint = "https://fra.cloud.appwrite.io/v1"
    static let projectID = "6b1dbd900025ccc777bd"
    /// Where passes are synced: the `Tickets` table. See `docs/appwrite.md`.
    static let databaseID = "6b1e592f0015a45040ed"
    static let ticketsTableID = "6b1e6b30001aaa906630"
    /// The airport list the app keeps a copy of.
    static let airportsTableID = "airports"
    /// The function that looks flights up. See `functions/flight-status`.
    static let flightStatusFunctionID = "flight-status"
    /// The web page where a password reset finishes. Reset emails can't be sent without one.
    static let recoveryURL = ""

    static var isConfigured: Bool { !endpoint.isEmpty && !projectID.isEmpty }
}
