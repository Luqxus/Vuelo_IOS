#!/bin/bash
# Runs a command with secrets, and only the ones it asks for:
#
#   scripts/with-secrets.sh app e2e -- some command
#
#   app    the Appwrite IDs, in vuelo/Appwrite.local.json while the command runs. The app is built with them
#   e2e    TEST_RUNNER_E2E_PASSWORD, which Xcode hands to the tests as E2E_PASSWORD
#   admin  APPWRITE_API_KEY, for the scripts that change the Appwrite project
#
# `scripts/with-secrets.sh app --keep` writes the IDs and leaves them there, for building in Xcode.
# They come from environment variables, as on Codemagic, or else from .env. Nothing here prints them.
# How to set it up: docs/secrets.md.
set -euo pipefail
cd "$(dirname "$0")/.."

ids=vuelo/Appwrite.local.json
names=(APPWRITE_ENDPOINT APPWRITE_PROJECT_ID APPWRITE_DATABASE_ID APPWRITE_TICKETS_TABLE_ID
    APPWRITE_AIRPORTS_TABLE_ID E2E_PASSWORD APPWRITE_API_KEY)

# Prints an error and stops the script. Arguments: the message.
fail() { echo "error: $*" >&2; exit 1; }

# Prints a variable from the environment, or else from .env. The file is read as text, never run, so a value can
# hold any character.
value_of() {
    local value=${!1:-}
    if [ -z "$value" ] && [ -f .env ]; then
        value=$(sed -n "s/^$1=//p" .env | tail -1 | tr -d '\r')
    fi
    [ -n "$value" ] || fail "$1 is not set. Where it goes: docs/secrets.md."
    printf '%s' "$value"
}

# Writes the Appwrite IDs to the file the app is built with, which only the owner can read.
write_ids() {
    local endpoint project database tickets airports
    endpoint=$(value_of APPWRITE_ENDPOINT)
    project=$(value_of APPWRITE_PROJECT_ID)
    database=$(value_of APPWRITE_DATABASE_ID)
    tickets=$(value_of APPWRITE_TICKETS_TABLE_ID)
    airports=$(value_of APPWRITE_AIRPORTS_TABLE_ID)
    (umask 077; python3 -c '
import json, sys
names = ["endpoint", "projectID", "databaseID", "ticketsTableID", "airportsTableID"]
print(json.dumps(dict(zip(names, sys.argv[1:])), indent=2))
' "$endpoint" "$project" "$database" "$tickets" "$airports" >"$ids")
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

password='' key=''
for name in "${wanted[@]}"; do
    case $name in
    app)
        # A file kept for Xcode stays; otherwise it goes when the command ends, however it ends.
        [ -e "$ids" ] || trap 'rm -f "$ids"' EXIT
        write_ids
        ;;
    e2e) password=$(value_of E2E_PASSWORD) ;;
    admin) key=$(value_of APPWRITE_API_KEY) ;;
    *) fail "Unknown secret: $name" ;;
    esac
done

# The command gets only what was asked for, whatever else was set.
unset "${names[@]}"
[ -z "$password" ] || export TEST_RUNNER_E2E_PASSWORD="$password"
[ -z "$key" ] || export APPWRITE_API_KEY="$key"
"$@"
