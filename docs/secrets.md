# Secrets

IDs, keys and passwords are kept in Google Secret Manager, never in this repo. Each person and each build job signs
in as itself and can read only what it has been given.

| Secret | What it holds | Developer | Build job | E2E job |
| --- | --- | --- | --- | --- |
| `vuelo-app-config` | The Appwrite endpoint, project, database and table IDs | Yes | Yes | Yes |
| `vuelo-e2e-password` | The password of the end-to-end test accounts | If they run those tests | No | Yes |
| `vuelo-appwrite-api-key` | An Appwrite API key, for `scripts/` | Only if they manage Appwrite | No | No |

`AEROAPI_KEY` is not here: only the `flight-status` function uses it, so it is a secret variable in Appwrite.

The app is built with the IDs, so anyone who has the app can find them. What protects the data is Appwrite's own
permissions. The password and the API key are never built into the app.

## On your Mac

```sh
brew install --cask gcloud-cli
gcloud auth login
gcloud config set project PROJECT_ID
```

The `make` commands then fetch what they need. The password and the key stay in memory. The IDs are in
`vuelo/Appwrite.local.json` only while a build runs, unless you ran `make config` to build in Xcode. After a
factory reset, do these three steps again; there is nothing else to restore.

## Setting it up, once

This needs an owner of the Google Cloud project, with billing turned on.

```sh
gcloud services enable secretmanager.googleapis.com

# The IDs. Paste the JSON below with your own values, then press Control-D.
gcloud secrets create vuelo-app-config --replication-policy=automatic --data-file=-

# A new password for the test accounts, never shown.
python3 -c 'import secrets; print(secrets.token_urlsafe(24) + "-aA1", end="")' |
  gcloud secrets create vuelo-e2e-password --replication-policy=automatic --data-file=-

# The Appwrite API key. Paste it, then press Control-D twice, without Return, so no line break is saved.
gcloud secrets create vuelo-appwrite-api-key --replication-policy=automatic --data-file=-
```

```json
{
  "endpoint": "https://REGION.cloud.appwrite.io/v1",
  "projectID": "",
  "databaseID": "",
  "ticketsTableID": ""
}
```

To change a value later, use `gcloud secrets versions add NAME --data-file=-`. Old versions are kept until you
disable or destroy them; destroy the old version of anything that leaked.

To record who reads what, open **IAM & Admin > Audit Logs** in the Google Cloud console and turn on **Data Read** for
the Secret Manager API.

### Giving a person access

One secret at a time:

```sh
gcloud secrets add-iam-policy-binding vuelo-app-config \
  --member=user:NAME@example.com --role=roles/secretmanager.secretAccessor
```

`remove-iam-policy-binding` takes it away. Then change whatever they could read, as they may have a copy. Owners of
the Google Cloud project can read every secret.

### Codemagic

Codemagic has no documented way to sign in to Google without a stored key, so each workflow in `codemagic.yaml` has a
service account with a key.

```sh
PROJECT=$(gcloud config get-value project)
for JOB in build e2e; do
  gcloud iam service-accounts create vuelo-$JOB --display-name="Codemagic $JOB"
  gcloud secrets add-iam-policy-binding vuelo-app-config \
    --member=serviceAccount:vuelo-$JOB@$PROJECT.iam.gserviceaccount.com --role=roles/secretmanager.secretAccessor
done
gcloud secrets add-iam-policy-binding vuelo-e2e-password \
  --member=serviceAccount:vuelo-e2e@$PROJECT.iam.gserviceaccount.com --role=roles/secretmanager.secretAccessor
```

Copy each account's key straight to the clipboard, so that it is never a file:

```sh
gcloud iam service-accounts keys create /dev/stdout --iam-account=vuelo-build@$PROJECT.iam.gserviceaccount.com | pbcopy
```

In Codemagic, open the app's **Environment variables**, paste it as `GOOGLE_SERVICE_ACCOUNT_KEY`, tick **Secret** and
put it in the group `google_build`. Do the same for `vuelo-e2e` with the group `google_e2e`, then clear the clipboard
with `pbcopy </dev/null`.

A Codemagic group belongs to the app, not to one workflow. Anyone who can change `codemagic.yaml` on a branch that
Codemagic builds, or start a build there, could use either group. So limit who can push and who is on the
Codemagic team. If a key leaks, delete it in Google and make another.
