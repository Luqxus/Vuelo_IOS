# Flights

What the app shows beyond the pass itself: live tracking, weather, airport names and reminders.

## Live tracking

Flight details and Nerd stats use FlightAware's AeroAPI. Each lookup is billed, so the app asks the `flight-status`
function, which holds the key.

```mermaid
sequenceDiagram
    participant S as Flight screen
    participant T as FlightTracker
    participant F as flight-status
    participant A as AeroAPI
    S->>T: load the flight
    alt more than 2 days ahead, or more than 9 days ago
        T-->>S: too early or too old
    else a recent answer is known
        T-->>S: that answer
    else
        T->>F: flight number, airports and day
        F->>F: check sign in and the request
        F->>A: flights with that number
        A-->>F: flights
        F->>F: pick the one that leaves that day
        opt in the air or landed
            F->>A: where it has been
            A-->>F: positions
        end
        F-->>T: status, or not found
        T-->>S: live status
    end
```

How long an answer is used again:

| When | For |
| --- | --- |
| The flight is in the air | 3 minutes |
| Any other time | 15 minutes |
| The person pulled to refresh | 1 minute |

Failures aren't kept, so the next try asks again. Answers are forgotten when the app closes.

### What the function answers

| Code | Meaning | What the app says |
| --- | --- | --- |
| 200 | The status, or `found: false` | The status, or that there is no live information |
| 400 | The request makes no sense | Couldn't get flight information |
| 401 | Not signed in | Couldn't get flight information |
| 429 | AeroAPI is being asked too often | Couldn't get flight information |
| 501 | The function has no AeroAPI key | Tracking isn't set up |
| 502 | AeroAPI failed | Couldn't get flight information |

If Appwrite itself refuses the call, because the function is missing or the person may not run it, the app also says that
tracking isn't set up.

The function turns AeroAPI's times into each airport's own clock, [the way passes keep them](passes.md#times). It also
converts altitudes to feet and the distance flown to nautical miles, and sends at most 120 positions. The answer's shape
is written in two places that must match: `status` in `functions/flight-status/main.go` and `FlightStatus` in
`vuelo/Tickets/FlightStatus.swift`.

## Weather

Nerd stats shows the weather at both airports, for the hour the flight leaves or lands, and a week's outlook where it
lands. It loads after the flight, so a delayed flight gets the weather for its new times.

`WeatherTracker` asks Open-Meteo directly, with only the airport's position. It uses an answer again for 30 minutes, and
covers from 90 days ago to 14 days ahead. Open-Meteo is free for non-commercial use only.

## The airport list

The app keeps its own copy of the `Airports` table, so it can name an airport, place it on a map and spot an unknown code
without a connection.

```mermaid
flowchart TD
    open[App opens or comes back] --> has{Is there a list?}
    has -->|no| all[Fetch every airport]
    has -->|yes| day{Checked in the last 24 hours?}
    day -->|yes| stop[Do nothing]
    day -->|no| changed[Fetch rows changed since last time]
    all --> write[Save to the phone's database]
    changed --> write
    write --> remember[Remember the latest change]
```

The list is kept with SwiftData, and is written away from the main thread because it has thousands of rows. The latest
change is only remembered once every page has arrived, so an interrupted download starts again.

A deleted row is never noticed. To take an airport out, set its `active` column to false.

## Boarding reminders

The app sets a notification for an hour before each flight boards. They are the phone's own notifications, so they arrive
without a connection.

- A scanned pass has no boarding time. The app then counts boarding as 30 minutes before departure.
- The reminder needs the real moment, so the app asks Apple Maps for the airport's time zone once and keeps it. If the
  time zone isn't known, no reminder is set, as one hours off would be worse than none.
- All reminders are set again whenever the passes or the language change, and when the app comes back.
- iOS asks for permission only when there is a reminder to set. At most 60 are set, because iOS keeps no more than 64.
- Signing out removes them.
