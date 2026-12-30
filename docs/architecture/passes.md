# Passes

A `Pass` is one boarding pass: the flight, the passenger, the seat and the text of the barcode.

## Adding a pass

```mermaid
flowchart TD
    camera[Scan with the camera] --> codes[Text of the barcodes]
    file[Upload a picture or PDF] --> vision[Vision finds the barcodes]
    vision --> codes
    codes --> parse{Is one a boarding pass?}
    parse -->|no| none[Say that no pass was found]
    parse -->|yes| names[Fill in airline, airport and city names]
    names --> check[The person checks it and types the times]
    check --> save[PassLibrary saves it on the phone]
    save --> sync[Sync to the account]
```

All of this happens on the phone, apart from the sync. Airlines print the same kind of barcode (IATA's "BCBP"), whose
fields have fixed widths, and `Bcbp` reads the first flight in it. The barcode leaves some things out:

- **The year.** It only has the day of the year, so the app uses the year that puts the flight closest to today.
- **The times.** The person types them. Landing at an earlier hour than take-off counts as the next day.
- **Names.** Airlines and common airports are built into the app (`FlightDirectory`). The
  [airport list](flights.md#the-airport-list) adds full airport names.

Adding the same passenger on the same flight again replaces the earlier pass.

## Times

A time on a pass is the airport's own clock, as printed. The app stores it as if it were GMT and shows it in GMT, so
08:45 always reads 08:45, wherever the phone is.

**Never compare these times with the current time directly.** They can be most of a day apart. Code that needs the real
moment, such as reminders, looks up the airport's time zone first.

## On the phone

`PassLibrary` holds the passes, and `FilePassStore` keeps them in `passes.json`. Along with the passes, the file has what
syncing needs:

| Field | What it means |
| --- | --- |
| `ownerID` | The account the passes belong to, once known |
| `isConfirmed` | False from a sign in until the account is known. Passes are hidden while it is false |
| `passes` | The passes |
| `pending` | Passes that still have to be uploaded |
| `removed` | Passes deleted here that still have to be deleted from the account |

If the file can't be read, the app says so and won't save over it.

## Syncing

A sync runs when Home opens, when the person pulls to refresh, after a pass is added or deleted, and before logging out.

```mermaid
sequenceDiagram
    participant H as Home
    participant L as PassLibrary
    participant F as passes.json
    participant A as Appwrite
    H->>L: add(pass)
    L->>F: save, marked as pending
    L-->>H: shown straight away
    H->>L: sync()
    L->>A: who is signed in?
    A-->>L: account ID
    opt a different account from last time
        L->>L: clear the old account's passes
    end
    loop each pending pass
        L->>A: create or replace the row
        L->>F: no longer pending
    end
    loop each removed pass
        L->>A: delete the row
        L->>F: no longer waiting
    end
    L->>A: fetch every pass
    A-->>L: passes
    L->>F: save them, except those changed here
```

- **If it fails**, what is left stays marked and the next sync carries on. Home shows "not backed up" if passes are still waiting.
- **Only one sync runs at a time.** One asked for meanwhile runs after it.
- **Changes on this phone win.** A pass waiting to be uploaded or deleted isn't replaced by the account's copy.

### Known limit

A pass deleted on one phone stays on the person's other phones. The app can't tell a pass that was deleted elsewhere from
one the account never had.

## In the account

Each pass is a row in the `Tickets` table, with the pass's ID as the row's ID. That is why uploading twice makes no
duplicate. Text is cut to fit its column, because Appwrite would refuse the row otherwise.

The columns are written in two places that must match: `vuelo/Tickets/PassRow.swift` and
`scripts/create-tickets-table.py`.
