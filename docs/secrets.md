# Secrets

IDs, keys and passwords are never in this repo. Builds read them from environment variables: on a Mac from a `.env`
file that git ignores, and on GitHub and Codemagic from their own secrets. The names are the same everywhere.

| Variable | What it is | On a Mac | On GitHub and Codemagic |
| --- | --- | --- | --- |
| `APPWRITE_ENDPOINT` | The Appwrite API address | Yes | Yes |
| `APPWRITE_PROJECT_ID` | The Appwrite project | Yes | Yes |
| `APPWRITE_DATABASE_ID` | Its database | Yes | Yes |
| `APPWRITE_TICKETS_TABLE_ID` | Its `Tickets` table | Yes | Yes |
| `APPWRITE_AIRPORTS_TABLE_ID` | Its `Airports` table | Yes | Yes |
| `E2E_PASSWORD` | The password of the end-to-end test accounts | To run those tests | Never |
| `APPWRITE_API_KEY` | An Appwrite API key, for `scripts/` | Only to manage Appwrite | Never |

`AEROAPI_KEY` is not here: only the `flight-status` function uses it, so it is a secret variable in Appwrite.

The app is built with the IDs, so anyone who has the app can find them. What protects the data is Appwrite's own
permissions. The password and the API key are never built into the app.

## On a Mac

```sh
brew install appwrite
appwrite login
make env
```

`make env` uses your Appwrite login to find the IDs and writes them to `.env`. It also makes an `E2E_PASSWORD` if there
is none; any strong password works, as every test run makes new accounts. It keeps everything else in the file, so it
is safe to run again. Add `APPWRITE_API_KEY` by hand if you need it.

Without access to the Appwrite project, copy `.env.example` to `.env`, run `chmod 600 .env`, and ask someone for the
IDs. Don't put quotes around the values.

The `make` commands read `.env` and pass on only what each one needs. To build in Xcode, run `make config` first.

After a factory reset, do the three steps above again. There is nothing to back up: the API key can be replaced in the
Appwrite console.

## On GitHub

In the repo, open **Settings > Secrets and variables > Actions** and add the five `APPWRITE_` values above as repository secrets. Only the
builds of a version tag use them; the unit tests need none. While the repo is public, GitHub does not keep the built
apps, because others could download them and read the IDs.

## On Codemagic

Open the app's **Environment variables** and add the same five to the group `appwrite`. Tick **Secret** for each, so
they are hidden in the logs and can't be read back.

On both, anyone who can push to this repo could change a workflow to use the secrets, so limit who can.

## When someone leaves, or something leaks

Remove them from GitHub, Codemagic and Appwrite. If they had the API key, delete it in Appwrite and make another.
Change `E2E_PASSWORD` in `.env`. The IDs can stay as they are.
