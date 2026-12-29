# Vuelo for iOS

A SwiftUI app that keeps your boarding passes in one place. Add a pass from a photo, a PDF or the camera, and
Vuelo reads its barcode, keeps it on the phone and syncs it to your account. It also tracks the flight live,
shows the weather at both airports and unlocks with a PIN or Face ID.

Website: <https://vuelo.space>

Not built yet: flight alerts.

## What you need

- A Mac with **Xcode 27.2 or later**. The app targets iOS 27.2.
- An iOS 27.2 or later Simulator, or an iPhone.
- The [Appwrite CLI](https://appwrite.io/docs/tooling/command-line/installation), which looks up the settings the app
  is built with, and [Homebrew](https://brew.sh) to install it.
- Only for the flight tracking function: [Go](https://go.dev/dl/) 1.27 or later.

## 1. Set up Xcode

1. Install Xcode from the [App Store](https://apps.apple.com/app/xcode/id497799835) or from
   [Apple's downloads](https://developer.apple.com/download/applications/).
2. Open it once, accept the licence and let it install its components.
3. In **Xcode > Settings > Components**, install the iOS platform if it isn't there yet.
4. To build from the terminal, point the command line tools at Xcode:

   ```sh
   sudo xcode-select -s /Applications/Xcode.app
   xcodebuild -version
   ```

   If this is skipped, `xcodebuild` may stop with "tool 'xcodebuild' requires Xcode".

## 2. Install the Appwrite CLI

```sh
brew install appwrite
appwrite login
appwrite list-projects
```

Log in with an account that has access to the Vuelo project. The last command should list **Vuelo**; if it doesn't, ask
for access.

## 3. Clone the repo

```sh
git clone git@github.com:Luqxus/Vuelo_IOS.git
cd Vuelo_IOS
```

This needs an [SSH key on your GitHub account](https://docs.github.com/en/authentication/connecting-to-github-with-ssh).
The main branch is `develop`.

## 4. Set up the project

```sh
open vuelo.xcodeproj
```

Xcode downloads the packages (Appwrite and what it needs) the first time. This can take a few minutes; if it
fails, choose **File > Packages > Resolve Package Versions**.

The Appwrite IDs are not in this repo. This looks them up with the Appwrite CLI and saves them in `.env`, which git
ignores:

```sh
make env
```

Without access to the project, copy `.env.example` to `.env` and ask for the values. See [docs/secrets.md](docs/secrets.md).

`make run` builds the app with them. To build in Xcode instead, run `make config` first; it writes them to
`vuelo/Appwrite.local.json`, which git ignores. With them, signing up creates a real account. Without them, Xcode
builds an app that accepts any sign in and stays on the phone.

To run on an iPhone, select the `vuelo` target, open **Signing & Capabilities** and choose your team. If Xcode
says the bundle ID is taken, use one of your own.

## 5. Build and run

In Xcode, choose the **vuelo** scheme and a Simulator, then press **Command-R**.

From the terminal:

| Command | What it does |
| --- | --- |
| `make run` | Builds the app and opens it in the Simulator |
| `make run:build` | Only makes a Debug build for the Simulator |
| `make run:build-release` | Only makes an unsigned Release build for the Simulator, not for an iPhone or the App Store |

They use the iPhone 18 Pro Simulator. For another one, add `DEVICE='iPhone 17'`;
`xcrun simctl list devices available` lists yours.

## 6. Run the tests

In Xcode, press **Command-U** to run everything. The UI tests take the longest.

From the terminal:

| Command | What it runs |
| --- | --- |
| `make run:tests` | Unit, integration and UI tests. Needs no secrets |
| `make run:tests-ci` | Only the unit tests, as Codemagic does on every push |
| `make run:e2e` | End-to-end tests on the real Appwrite project |

`DEVICE` works here too.

| Target | Folder | What it covers |
| --- | --- | --- |
| `vueloTests` | `Tests/Unit` | Logic and view models |
| `vueloIntegrationTests` | `Tests/Integration` | The PIN, saved passes, barcodes and the account flow |
| `vueloUITests` | `Tests/UI` | The app on screen, with made-up data and its own storage |

The end-to-end tests in `Tests/UI` use the real Appwrite project and leave accounts behind, so only
`make run:e2e` runs them. See [docs/appwrite.md](docs/appwrite.md#end-to-end-tests).

The flight tracking function has its own tests:

```sh
cd functions/flight-status
go test ./...
```

## 7. Release

Codemagic runs the unit tests on every push, and GitHub only allows a merge once they pass. Run the others on your Mac with `make run:tests` before a release. Then
push a version tag:

```sh
git tag v1.0.0
git push origin v1.0.0
```

GitHub then builds the app in Debug and Release, and Codemagic makes a Release build. For now these are unsigned builds
for the Simulator, not for the App Store. Both need the Appwrite IDs: see [docs/secrets.md](docs/secrets.md).

## Where things are

| Folder | What is in it |
| --- | --- |
| `vuelo` | The app |
| `Tests` | Its tests |
| `functions/flight-status` | The Appwrite function that looks flights up, in Go |
| `docs` | How to set up Appwrite, flight tracking and the secrets |
| `data` | The airport list |
| `scripts` | Setting up Appwrite and the end-to-end tests |
