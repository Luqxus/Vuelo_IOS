# Vuelo for iOS

Vuelo keeps your boarding passes in one place. Add a pass from a photo, a PDF or the camera, and it reads the barcode,
keeps the pass on your phone and syncs it to your account. It also tracks the flight live, shows the weather at both
airports and unlocks with a PIN or Face ID.

Website: <https://vuelo.space>

<p align="center">
  <img src="docs/images/tickets.webp" width="30%" alt="Home, with today's boarding pass open and its barcode ready to scan">
  <img src="docs/images/detail.webp" width="30%" alt="A boarding pass from Johannesburg to Cape Town, with its times, gate and seat">
  <img src="docs/images/map.webp" width="30%" alt="Nerd stats: the flight on a map, with its altitude, speed and distance flown">
</p>

## Quick start

You need a Mac with [Xcode 27.2 or later](https://apps.apple.com/app/xcode/id497799835), [Homebrew](https://brew.sh)
and access to the Vuelo project in Appwrite.

```sh
# 1. Install the Appwrite CLI and log in
brew install appwrite
appwrite login

# 2. Clone the repo
git clone git@github.com:Luqxus/Vuelo_IOS.git
cd Vuelo_IOS

# 3. Get the app's settings from Appwrite, then build and run it
make env
make run
```

The first build downloads the app's packages, which can take a few minutes.

- **New to Xcode?** Open it once first, accept the licence and let it install its components, including iOS.
- **No access to Appwrite?** Copy `.env.example` to `.env` and ask for the values.
- **Can't clone?** You need an
  [SSH key on your GitHub account](https://docs.github.com/en/authentication/connecting-to-github-with-ssh).

Signing up in the app creates a real account.

## Commands

| Command | What it does |
| --- | --- |
| `make run` | Builds the app and opens it in the Simulator |
| `make run:build` | Makes a Debug build |
| `make run:build-release` | Makes an unsigned Release build |
| `make run:tests` | Runs the unit, integration and UI tests |
| `make run:tests-ci` | Runs only the unit tests, as Codemagic does |
| `make run:e2e` | Runs the end-to-end tests, which leave accounts behind in the real Appwrite project |
| `make env` | Fills in `.env` from Appwrite |
| `make config` | Gives Xcode the settings in `.env` |

They use the iPhone 18 Pro Simulator. For another one, add `DEVICE='iPhone 17'`.

The flight tracking function is written in [Go](https://go.dev/dl/) 1.27. To run its tests:

```sh
cd functions/flight-status
go test ./...
```

## Using Xcode

Run `make config` once, open `vuelo.xcodeproj`, choose the **vuelo** scheme and press **Command-R** to run or
**Command-U** to test. Without `make config`, the app accepts any sign in and keeps everything on the phone.

To run on an iPhone, open **Signing & Capabilities** for the `vuelo` target and choose your team. If Xcode says the
bundle ID is taken, use one of your own.

## Before you commit

Every function needs docs: what it does, its parameters and what it returns. A pre-commit hook checks this. Turn it on
once in each clone:

```sh
git config core.hooksPath .githooks
```

## Releasing

Codemagic runs the unit tests on every pull request into `develop`, which can only be merged once they pass. It doesn't
run them again after the merge, so before a release, run `make run:tests` on your Mac. Then push a version tag:

```sh
git tag v1.0.0
git push origin v1.0.0
```

Codemagic then makes a Release build. For now it is unsigned and only runs in the Simulator.

## Where things are

| Folder | What is in it |
| --- | --- |
| `vuelo` | The app, in SwiftUI |
| `Tests` | Unit, integration and UI tests |
| `functions/flight-status` | The Appwrite function that looks flights up |
| `scripts` | What the `make` commands use, and setting up Appwrite |
| `data` | The airport list |

- [docs/index.md](docs/index.md): how the app and its backend are built, with diagrams
- [docs/appwrite.md](docs/appwrite.md): setting up Appwrite, flight tracking and the end-to-end tests
- [docs/secrets.md](docs/secrets.md): where IDs, keys and passwords are kept
- [docs/code-docs.md](docs/code-docs.md): how to document functions
