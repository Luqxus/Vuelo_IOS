#!/bin/bash
# Runs a command with secrets from Google Secret Manager, and only the ones it asks for:
#
#   scripts/with-secrets.sh app e2e -- some command
#
#   app    the Appwrite IDs, in vuelo/Appwrite.local.json while the command runs. The app is built with them
#   e2e    TEST_RUNNER_E2E_PASSWORD, which Xcode hands to the tests as E2E_PASSWORD
#   admin  APPWRITE_API_KEY, for the scripts that change the Appwrite project
#
# `scripts/with-secrets.sh app --keep` writes the IDs and leaves them there, for building in Xcode.
# Nothing here is printed. Who can read what, and how to set it up: docs/secrets.md.
set -euo pipefail
cd "$(dirname "$0")/.."

ids=vuelo/Appwrite.local.json

fail() { echo "error: $*" >&2; exit 1; }

command -v gcloud >/dev/null || fail "gcloud is missing. Install it with: brew install --cask gcloud-cli"

read_secret() {
    gcloud secrets versions access latest --secret="$1" ${VUELO_SECRETS_PROJECT:+--project="$VUELO_SECRETS_PROJECT"} ||
        fail "Couldn't read $1. Sign in with 'gcloud auth login', and check you have access to it (docs/secrets.md)."
}

write_ids() {
    local value
    value=$(read_secret vuelo-app-config)
    # A build without IDs would accept any sign in, so stop here if one is missing.
    python3 -c '
import json, sys
needed = ["endpoint", "projectID", "databaseID", "ticketsTableID"]
try:
    config = json.load(sys.stdin)
    missing = [name for name in needed if not config.get(name)]
except (ValueError, AttributeError):
    sys.exit("error: vuelo-app-config is not a JSON object")
if missing:
    sys.exit("error: vuelo-app-config has no " + ", ".join(missing))
' <<<"$value"
    (umask 077; printf '%s\n' "$value" >"$ids")
}

wanted=()
while [ $# -gt 0 ] && [ "$1" != "--" ] && [ "$1" != "--keep" ]; do wanted+=("$1"); shift; done
[ ${#wanted[@]} -gt 0 ] && [ $# -gt 0 ] || fail "Usage: scripts/with-secrets.sh app|e2e|admin ... -- command"

if [ "$1" = "--keep" ]; then
    [ "${wanted[*]}" = app ] || fail "Only the app's IDs can be kept in a file."
    write_ids
    echo "Wrote $ids. Delete it when you no longer build in Xcode."
    exit
fi
shift
[ $# -gt 0 ] || fail "No command to run."

for name in "${wanted[@]}"; do
    case $name in
    app)
        # A file kept for Xcode stays; otherwise it goes when the command ends, however it ends.
        [ -e "$ids" ] || trap 'rm -f "$ids"' EXIT
        write_ids
        ;;
    e2e)
        TEST_RUNNER_E2E_PASSWORD=$(read_secret vuelo-e2e-password)
        export TEST_RUNNER_E2E_PASSWORD
        ;;
    admin)
        APPWRITE_API_KEY=$(read_secret vuelo-appwrite-api-key)
        export APPWRITE_API_KEY
        ;;
    *) fail "Unknown secret: $name" ;;
    esac
done
"$@"
