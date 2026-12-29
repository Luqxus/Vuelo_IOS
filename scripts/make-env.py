#!/usr/bin/env python3
"""Fills in .env with the Appwrite IDs, using your own Appwrite login. Used by make env.

It finds the project and tables by name, so rename them here too if they change in Appwrite. A test password is made
if there is none. Everything else already in .env is kept. Safe to run again.
"""
import json, os, pathlib, re, secrets, subprocess, sys, tempfile

PROJECT, TICKETS, AIRPORTS = "Vuelo", "Tickets", "Airports"
root = pathlib.Path(__file__).resolve().parent.parent
env = root / ".env"


def appwrite(*args):
    try:
        result = subprocess.run(["appwrite", *args, "--json"], capture_output=True, text=True, stdin=subprocess.DEVNULL,
                                timeout=60)
    except FileNotFoundError:
        sys.exit("error: The Appwrite CLI is missing. Install it with: brew install appwrite")
    except subprocess.TimeoutExpired:
        sys.exit("error: Appwrite did not answer. Check your connection and try again.")
    try:
        if result.returncode == 0:
            return json.loads(result.stdout)
    except ValueError:
        pass
    sys.exit(f"error: Appwrite refused 'appwrite {args[0]}'. Run 'appwrite login' and try again.\n{result.stderr.strip()}")


def only(items, what):
    if len(items) != 1:
        sys.exit(f"error: Expected one {what} in Appwrite, found {len(items)}.")
    return items[0]


def look_up():
    projects = appwrite("list-projects", "--limit", "5000").get("projects", [])
    project = only([p for p in projects if p["name"] == PROJECT], f"project called {PROJECT}")
    with tempfile.TemporaryDirectory() as folder:
        # Tells the CLI which project to use, without changing its settings.
        config = pathlib.Path(folder) / "appwrite.config.json"
        config.write_text(json.dumps({"projectId": project["$id"], "endpoint": project["endpoint"]}))
        use = ["--config-file", str(config)]
        found = []
        for database in appwrite("tablesdb", "list", *use).get("databases", []):
            tables = appwrite("tablesdb", "list-tables", "--database-id", database["$id"], *use).get("tables", [])
            ids = {t["name"]: t["$id"] for t in tables}
            if TICKETS in ids and AIRPORTS in ids:
                found.append((database["$id"], ids[TICKETS], ids[AIRPORTS]))
    database, tickets, airports = only(found, f"database with the tables {TICKETS} and {AIRPORTS}")
    return {"APPWRITE_ENDPOINT": project["endpoint"], "APPWRITE_PROJECT_ID": project["$id"],
            "APPWRITE_DATABASE_ID": database, "APPWRITE_TICKETS_TABLE_ID": tickets,
            "APPWRITE_AIRPORTS_TABLE_ID": airports}


def fill(text, values):
    for name, value in values.items():
        text, count = re.subn(rf"^{name}=.*$", lambda _: f"{name}={value}", text, flags=re.M)
        if not count:
            text = text.rstrip("\n") + f"\n{name}={value}\n"
    return text


values = look_up()
text = (env if env.exists() else root / ".env.example").read_text()
if not re.search(r"^E2E_PASSWORD=.", text, flags=re.M):
    values["E2E_PASSWORD"] = secrets.token_urlsafe(24) + "-aA1"

# Written beside it and then moved, so a failure never leaves half a file. mkstemp lets only the owner read it.
handle, new = tempfile.mkstemp(dir=root, prefix=".env.")
with os.fdopen(handle, "w") as file:
    file.write(fill(text, values))
os.replace(new, env)
print("Wrote .env with: " + ", ".join(values))
