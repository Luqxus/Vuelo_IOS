# Appwrite setup

Appwrite handles authentication, keeps a copy of each user's passes and holds the airport list. The project's endpoint and ID are in
`vuelo/Services/AppwriteConfig.swift`. If either is empty, a placeholder that accepts any sign in is used.

1. In the Appwrite console, add an Apple platform with the bundle ID `com.utopia.vuelo`.
2. In Auth settings, keep **Email/Password** on.
3. Sign in with Apple: open the Apple provider, turn on **Native sign-in** and add the bundle ID.
   In Xcode, add the **Sign in with Apple** capability to the app target (needs a paid developer account).
4. Password reset: host a page that completes the recovery, add its domain as a web platform, and set
   `recoveryURL`.

Never put an API key in the app.

## The tickets table

Passes are saved on the phone first and synced to the `Tickets` table (IDs in `AppwriteConfig.swift`). It already
exists in the current project. In a new project, create the database and table once:

```sh
APPWRITE_API_KEY=... python3 scripts/create-tickets-table.py
```

Row security is on and the table only grants `create("users")`, so a row can be read and changed only by the
user who added it. Passes hold passenger names, booking references and barcodes: publish a privacy policy
before releasing the app.

## The airports table

The app keeps its own copy of the `Airports` table (`airports` in the same database), so codes can be checked
offline. Anyone can read it; only the console or an API key can change it. To fill it, import `data/airports.csv`
in the console. `data/airports.json` is the source the CSV was cleaned from.

The app downloads the whole list once, then asks at most daily for rows changed since. To remove an airport,
set `active` to false: a deleted row is never noticed by phones that already have it. To add one, use its IATA
code as the row ID.

## Flight tracking

Flight details and Nerd stats come from FlightAware's AeroAPI. The key is billed per lookup, so it is held by the
`flight-status` function (`functions/flight-status`) and never by the app.

1. Create an AeroAPI key at flightaware.com/aeroapi. The Personal tier is for personal or academic use only;
   releasing the app needs a paid tier. Lookups beyond the free allowance are billed.
2. In the Appwrite console, create a function with the ID `flight-status`: Python runtime, entrypoint `main.py`,
   build command `pip install -r requirements.txt`, execute access `Users`, timeout 30 seconds.
3. Add the variables `AEROAPI_KEY` (secret) and `ALLOWED_USER_IDS`: the user IDs that may look flights up,
   separated by commas, or `*` for anyone signed in.
4. Deploy the `functions/flight-status` folder.

Run its tests with `python3 -m unittest test_main` in that folder.

## End-to-end tests

`Tests/UI/AuthE2ETests.swift` signs up and signs in against the real project, and `FlightE2ETests.swift` adds a
flight and checks it syncs to its owner only (it needs the table above). They are skipped unless asked for.

Every test account gets the same password, kept in `Tests/.e2e-password`, which git ignores. Make it once per
machine. Xcode's test logs record what is typed, so don't share them.

```sh
python3 scripts/create-e2e-password.py
TEST_RUNNER_E2E=1 xcodebuild test -project vuelo.xcodeproj -scheme vuelo \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' \
  -only-testing:vueloUITests/AuthE2ETests -only-testing:vueloUITests/FlightE2ETests
```

The auth tests leave one `e2e-…@example.com` account per run, the flight tests two and one row.
`scripts/delete-e2e-users.py` lists and deletes the accounts; delete the rows in the console.
Sign in with Apple and password reset are not covered.
