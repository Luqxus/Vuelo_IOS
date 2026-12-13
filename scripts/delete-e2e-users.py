#!/usr/bin/env python3
"""Lists, and with --delete removes, the accounts the end-to-end tests leave behind.

Needs an Appwrite API key with the users.read and users.write scopes, kept out of the repo:
    APPWRITE_API_KEY=... python3 scripts/delete-e2e-users.py [--delete]
"""
import json, os, pathlib, re, sys, urllib.parse, urllib.request

config = (pathlib.Path(__file__).parent.parent / "vuelo/Services/AppwriteConfig.swift").read_text()
endpoint = re.search(r'endpoint = "([^"]+)"', config).group(1)
project = re.search(r'projectID = "([^"]+)"', config).group(1)
key = os.environ.get("APPWRITE_API_KEY") or sys.exit("Set APPWRITE_API_KEY.")
ours = re.compile(r"e2e-[0-9a-f]{32}@example\.com")


def call(method, path):
    request = urllib.request.Request(endpoint + path, method=method, headers={
        "X-Appwrite-Project": project, "X-Appwrite-Key": key, "User-Agent": "vuelo-e2e-cleanup"})
    with urllib.request.urlopen(request, timeout=30) as response:
        body = response.read()
    return json.loads(body) if body else None


users, offset = [], 0
while True:
    queries = [{"method": "limit", "values": [100]}, {"method": "offset", "values": [offset]}]
    query = urllib.parse.urlencode([("queries[]", json.dumps(q)) for q in queries])
    page = call("GET", "/users?" + query)["users"]
    users += [u for u in page if ours.fullmatch(u["email"])]
    offset += len(page)
    if len(page) < 100:
        break

for user in users:
    print(user["email"])
    if "--delete" in sys.argv:
        call("DELETE", "/users/" + user["$id"])
print(f"{len(users)} test account(s)" + (" deleted" if "--delete" in sys.argv else " found; add --delete to remove them"))
