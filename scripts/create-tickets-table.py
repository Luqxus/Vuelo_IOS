#!/usr/bin/env python3
"""Creates the database and `Tickets` table where the app syncs passes, with the IDs in AppwriteConfig.swift.

Users can add rows; each row's permissions then limit it to its owner. Safe to run again.
Needs an Appwrite API key with the databases.write, tables.write and columns.write scopes,
kept out of the repo:
    APPWRITE_API_KEY=... python3 scripts/create-tickets-table.py
"""
import json, os, pathlib, re, sys, urllib.error, urllib.request

config = (pathlib.Path(__file__).parent.parent / "vuelo/Services/AppwriteConfig.swift").read_text()
def setting(name): return re.search(name + r' = "([^"]+)"', config).group(1)
endpoint, project = setting("endpoint"), setting("projectID")
database, table = setting("databaseID"), setting("ticketsTableID")
key = os.environ.get("APPWRITE_API_KEY") or sys.exit("Set APPWRITE_API_KEY.")


def create(path, body, what):
    request = urllib.request.Request(endpoint + path, data=json.dumps(body).encode(), method="POST", headers={
        "X-Appwrite-Project": project, "X-Appwrite-Key": key, "Content-Type": "application/json",
        "User-Agent": "vuelo-setup"})
    try:
        urllib.request.urlopen(request, timeout=30).close()
        print("Created", what)
    except urllib.error.HTTPError as error:
        if error.code != 409:
            sys.exit(f"Could not create {what}: {error.code} {error.read().decode()}")
        print("Already there:", what)


def text(name, size, required=True):
    return {"key": name, "type": "varchar", "size": size, "required": required}


# The sizes match PassRow.swift.
columns = [
    text("airline", 100, False), text("flightNumber", 16), text("fromCode", 8), text("fromCity", 100, False),
    text("fromAirport", 150, False), text("toCode", 8), text("toCity", 100, False), text("toAirport", 150, False),
    text("passenger", 100, False), text("seat", 8, False), text("seatClass", 32, False),
    text("bookingReference", 16, False), text("barcode", 2000, False), text("gate", 8, False),
    text("terminal", 8, False),
    {"key": "departure", "type": "datetime", "required": True},
    {"key": "arrival", "type": "datetime", "required": False},
    {"key": "boarding", "type": "datetime", "required": False},
    {"key": "refundable", "type": "boolean", "required": True},
]

create("/tablesdb", {"databaseId": database, "name": "Production TablesDB"}, f"database {database}")
create(f"/tablesdb/{database}/tables", {
    "tableId": table, "name": "Tickets", "permissions": ['create("users")'], "rowSecurity": True,
    "columns": columns,
}, f"table {table}")
