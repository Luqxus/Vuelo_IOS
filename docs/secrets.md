# Secrets

IDs, keys and passwords are never in this repo. Builds read them from environment variables: on a Mac from a `.env`
file that git ignores, and on Codemagic from its environment variables. The names are the same in both.

| Variable | What it is | On a Mac | On Codemagic |
| --- | --- | --- | --- |
| `APPWRITE_ENDPOINT` | The Appwrite API address | Yes | Group `appwrite` |
| `APPWRITE_PROJECT_ID` | The Appwrite project | Yes | Group `appwrite` |
| `APPWRITE_DATABASE_ID` | Its database | Yes | Group `appwrite` |
| `APPWRITE_TICKETS_TABLE_ID` | Its `Tickets` table | Yes | Group `appwrite` |
| `E2E_PASSWORD` | The password of the end-to-end test accounts | To run those tests | Group `e2e` |
| `APPWRITE_API_KEY` | An Appwrite API key, for `scripts/` | Only to manage Appwrite | Never |
| `CODEMAGIC_API_TOKEN` | Your own Codemagic API token | To start builds from the terminal | Never |
| `CODEMAGIC_APP_ID` | The app on Codemagic | To start builds from the terminal | Never |

`AEROAPI_KEY` is not here: only the `flight-status` function uses it, so it is a secret variable in Appwrite.

The app is built with the IDs, so anyone who has the app can find them. What protects the data is Appwrite's own
permissions. The password and the API key are never built into the app.

## On a Mac

```sh
cp .env.example .env
chmod 600 .env
```

Fill it in, without quotes around the values. The IDs are in the Appwrite console. For `E2E_PASSWORD`, any strong
password works, as every run makes new accounts:

```sh
python3 -c 'import secrets; print(secrets.token_urlsafe(24) + "-aA1")'
```

The `make` commands read `.env` and pass on only what each one needs. To build in Xcode, run `make config` first.

**Keep a copy of `.env` in a password manager**, and share it with other developers from there, not by email or chat.
After a factory reset, copy it back. If it is lost, nothing is gone for good: the IDs are in the Appwrite console, and
the password and the API key can be replaced.

## On Codemagic

Open the app's **Environment variables** and add each variable with its group from the table. Tick **Secret** for all
of them, so they are hidden in the logs and can't be read back.

A Codemagic group belongs to the app, not to one workflow. Anyone who can change `codemagic.yaml` on a branch that
Codemagic builds, or start a build there, could use either group. So limit who can push and who is on the
Codemagic team.

### Starting builds from the terminal

`make ci:build` and `make ci:e2e` start the workflows in `codemagic.yaml` and wait for the result. They build the
current branch as it is on GitHub, so push first. Add these to `.env`:

- `CODEMAGIC_API_TOKEN`: in Codemagic, under **Account settings > API token**. It can do whatever you can do there, so
  each developer uses their own.
- `CODEMAGIC_APP_ID`: the part after `/app/` in the address of the app's page on Codemagic.

## When someone leaves, or something leaks

Remove them from Codemagic, GitHub and Appwrite. Then delete the API key in Appwrite and make another if they had it,
and change `E2E_PASSWORD` in Codemagic and `.env`. The IDs can stay as they are.
