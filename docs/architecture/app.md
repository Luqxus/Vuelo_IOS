# The app

The app is written in SwiftUI, for iOS 27.2 and later. Its only direct dependency is Appwrite's SDK.

## Layers

```mermaid
flowchart TD
    view[Views<br/>what is on screen] --> model[View models<br/>what a screen shows and does]
    model --> service[Services and stores<br/>rules and data shared by screens]
    service --> protocol[Protocols<br/>what is needed from outside]
    protocol -.-> real[Real versions<br/>Appwrite, Open-Meteo, Keychain, files]
    protocol -.-> fake[Stand-ins<br/>for tests, previews and builds without IDs]
```

- **Views** draw the screen and pass on taps. They hold no rules.
- **View models** are `@Observable` classes, one for each screen that needs one. They hold what is typed and shown, and
  don't know how data is stored or sent.
- **Services and stores** last as long as the app, and are shared. `SessionService`, `PassLibrary` and `AccountStore` are
  the main ones.
- **Protocols** describe what comes from outside:

| Protocol | Used for | Real version |
| --- | --- | --- |
| `AuthService` | Accounts | `AppwriteAuthService` |
| `PassStore` | Passes on the phone | `FilePassStore` |
| `PassRemote` | Passes in the account | `AppwritePassRemote` |
| `AirportRemote` | Changes to the airport list | `AppwriteAirportRemote` |
| `FlightStatusSource` | Live flights | `AppwriteFlightStatusSource` |
| `WeatherSource` | Weather | `OpenMeteoWeatherSource` |
| `PINService` | The PIN | `KeychainPINService` |
| `BiometricsService` | Face ID and Touch ID | `DeviceBiometricsService` |
| `NotificationScheduling` | Reminders | `SystemNotifications` |
| `BarcodeReader` | Barcodes in pictures and PDFs | `VisionBarcodeReader` |

## Starting up

`AppServices` makes every service once, at launch, and is passed down from there. There are no global services to look up.

```mermaid
flowchart TD
    launch[VueloApp] --> choice{AppServices.forLaunch}
    choice -->|built with Appwrite IDs| live[Real services]
    choice -->|built without them| local[Services that stay on the phone]
    choice -->|UI test, Debug builds only| test[Test services with their own storage]
    live --> root[RootView and RootViewModel]
    local --> root
    test --> root
    root --> screens[View models for each screen]
```

`RootViewModel` makes the view models for the main screens and gives each what it needs.

## Which screen shows

`SessionService` decides how far the person has got, and `RootView` shows the screen for it. Progress is remembered
between launches, but being unlocked is not, so every launch starts locked.

```mermaid
stateDiagram-v2
    [*] --> onboarding: first launch
    onboarding --> signedOut: finished
    signedOut --> createPIN: signed up or in
    createPIN --> offerBiometrics: PIN saved
    createPIN --> ready: PIN saved, no Face ID or Touch ID
    offerBiometrics --> ready: turned on or skipped
    ready --> locked: app goes to the background
    locked --> ready: PIN, Face ID or Touch ID
    locked --> signedOut: forgot PIN
    ready --> signedOut: logged out or reset PIN
```

A choice that was left unanswered, such as the Face ID offer, is asked again after the next unlock.

## Folders

| Folder in `vuelo` | What is in it |
| --- | --- |
| `Root` | The first view, which switches between the stages above |
| `Onboarding`, `Auth`, `Security` | The first launch, signing in, and the PIN and Face ID |
| `Tickets` | Home, adding a pass, pass details, flights and weather |
| `Settings` | Account, language, appearance, notifications and security |
| `Services` | Shared services, and the code that talks to Appwrite |
| `Airports` | The airport list kept on the phone |
| `DesignSystem` | Colours, fonts and shared controls |
| `Testing` | What UI tests start the app with |

## Threads

Code runs on the main thread unless it says otherwise: `SWIFT_DEFAULT_ACTOR_ISOLATION` is `MainActor`. Slow work moves
off it, such as reading barcodes and writing the airport list. Plain data types are marked `nonisolated`, so any thread
can use them.

## Languages

The app is in English, Spanish, French and Brazilian Portuguese. English is written in the code, and the rest are in
`Localizable.xcstrings`. The person can choose a language in Settings, and otherwise the app follows the iPhone.

## Tests

| Kind | What it runs on |
| --- | --- |
| Unit | View models and rules, with stand-ins from `Tests/Support` |
| Integration | Real files, Keychain and barcode reading, with no server |
| UI | The whole app with test services, chosen by launch arguments in `LaunchServices.swift` |
| End-to-end | The whole app on the real Appwrite project. Only `make run:e2e` runs them |
