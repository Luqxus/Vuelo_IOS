# Overview

Vuelo is an iOS app with a small backend. The app does most of the work, and keeps working without a connection. The
backend, in [Appwrite](https://appwrite.io), holds accounts, a copy of each person's passes and the airport list.

```mermaid
flowchart LR
    storage[(Phone storage)] <--> app[Vuelo app]
    app -->|sign in| auth
    app <-->|sync passes| tickets
    app -->|fetch changes| airports
    app -->|look up a flight| fn
    app -->|weather| meteo[Open-Meteo]
    app -->|maps and time zones| maps[Apple Maps]
    subgraph appwrite[Appwrite]
        auth[Accounts]
        tickets[(Tickets table)]
        airports[(Airports table)]
        fn[flight-status function]
    end
    fn -->|with the API key| aero[FlightAware AeroAPI]
```

| Part | What it does | Where it is |
| --- | --- | --- |
| Vuelo app | Everything the person sees, in SwiftUI | `vuelo` |
| Accounts | Sign up, sign in and the person's name | Appwrite's own |
| `Tickets` table | A copy of each person's passes, which only they can read | `scripts/create-tickets-table.py` |
| `Airports` table | The airport list, which anyone can read | Filled from `data/airports.csv` |
| `flight-status` function | Looks flights up, and keeps the AeroAPI key out of the app. In Go | `functions/flight-status` |
| Open-Meteo | The weather at both airports. Needs no key | `vuelo/Tickets/Weather.swift` |
| Apple Maps | The flight's map, and each airport's time zone | Built into iOS |

## Ideas behind it

- **The phone comes first.** A pass is saved on the phone before anything is sent, so it opens at the gate with no
  signal. See [Passes](passes.md).
- **Barcodes are read on the phone.** The picture or PDF of a boarding pass is never uploaded.
- **Keys stay out of the app.** Anyone can take an app apart, so it only holds Appwrite's IDs, which aren't secret on
  their own. The billed AeroAPI key is only in the function. See [Security](security.md).
- **Paid lookups are kept few.** Flight answers are used again for a while. See [Flights](flights.md).
- **Everything outside the app can be swapped.** Accounts, storage, flights and weather each sit behind a protocol, so
  tests and previews run without a server. See [The app](app.md).

## Without a backend

A build without the Appwrite IDs still runs. Any sign in is accepted and passes stay on the phone. There is no syncing,
flight tracking, weather, airport list or reminders. The unit, integration and UI tests don't need the IDs either.

## From code to a build

```mermaid
flowchart LR
    branch[Branch] --> pr[Pull request]
    pr --> tests[Codemagic runs the unit tests]
    tests -->|passed| develop[Merge into develop]
    develop --> tag[Version tag]
    tag --> release[Codemagic makes a Release build]
```

GitHub blocks the merge until the tests pass. The other tests run on developers' Macs, and the Release build is
unsigned, for the Simulator only. The [README](../../README.md) has the commands.
