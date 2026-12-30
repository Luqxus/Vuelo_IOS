# Security

## Signing in

The person signs up with an email and password, and Appwrite keeps the account. On the phone they then choose a 6-digit
PIN, which opens the app from then on. The PIN never leaves the phone.

```mermaid
sequenceDiagram
    participant P as Person
    participant V as Vuelo
    participant A as Appwrite
    participant K as Keychain
    P->>V: email and password
    V->>A: end any old session, then sign in
    A-->>V: session
    V->>V: hide passes until the account is known
    P->>V: choose a PIN
    V->>K: save a salted hash of it
    P->>V: turn on Face ID or skip
```

Two parts are written but need setting up first ([how to](../appwrite.md)):

- **Sign in with Apple** needs the capability in Xcode and the provider in Appwrite. Apple is sent a hash of a one-time
  value and Appwrite the value itself, so a stolen token can't be used again.
- **Password reset** needs a web page to finish on.

## Unlocking

```mermaid
flowchart TD
    locked[App is locked] --> how{How?}
    how -->|Face ID or Touch ID| bio{Recognised?}
    bio -->|yes| open[Unlocked]
    bio -->|no| locked
    how -->|PIN| pin{Right PIN?}
    pin -->|yes| open
    pin -->|no, attempts left| locked
    pin -->|no, third time| wait[Locked for 5 minutes]
    wait --> locked
    how -->|Forgot PIN| signin[PIN deleted, sign in again]
```

- The app locks when it goes to the background and at every launch.
- Wrong attempts are remembered, so restarting the app doesn't reset them. Moving the clock back can't make the wait
  longer than 5 minutes.
- Face ID can't be used during the 5 minutes either.
- The PIN is hashed with PBKDF2, 200,000 rounds and a random salt, which makes guessing slow.

The PIN protects the app on this phone. What protects the account is its password.

## What is stored where

| What | Where | Protection |
| --- | --- | --- |
| Passes | `passes.json` on the phone | Encrypted by iOS while the phone is locked |
| PIN | Keychain | Only a salted hash, which can't be moved to another phone |
| Name and email | User defaults | iOS's own app protection only |
| Settings and progress | User defaults | iOS's own app protection only |
| Airport list | A database on the phone | Not personal |
| Copy of the passes | `Tickets` table | Each row can only be read, changed or deleted by its owner |
| AeroAPI key | A secret variable of the function | Never sent to the app |
| Appwrite IDs | Inside the app | Not secret, but kept out of the repo |

Passes hold names, booking references and barcodes, so treat them as personal data.

**After logging out, `passes.json` stays on the phone.** The app hides the passes until someone signs in and their account
is known. If it is a different account, the old passes are cleared then.

## What leaves the phone

| Sent to | What |
| --- | --- |
| Appwrite | The account's name, email and password, and the passes |
| FlightAware, through the function | The flight number. Nothing about the passenger |
| Open-Meteo | An airport's position and a date |
| Apple Maps | An airport's position, and the area of the map on screen |

Pictures and PDFs of passes are read on the phone and not kept or sent.

## Who may do what in Appwrite

| | Signed out | Signed in | API key |
| --- | --- | --- | --- |
| Read airports | Yes | Yes | Yes |
| Change airports | No | No | Yes |
| Add a pass | No | Yes | Yes |
| Read or change a pass | No | Only their own | Yes |
| Look up a flight | No | Yes | No |

An API key can do everything it is given scopes for, so it is only used by scripts on a developer's Mac. See
[secrets.md](../secrets.md) for where keys and IDs are kept.
