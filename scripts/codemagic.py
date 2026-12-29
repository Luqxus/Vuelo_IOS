#!/usr/bin/env python3
"""Starts a workflow from codemagic.yaml on Codemagic and waits for its result.

It builds the current branch as it is on GitHub, so commit and push first. Used by make ci:build and make ci:e2e:
    scripts/with-secrets.sh codemagic -- python3 scripts/codemagic.py merge-to-develop
"""
import json, os, subprocess, sys, time, urllib.error, urllib.request

API = "https://codemagic.io/api/v3"
POLL_SECONDS = 15
ENDED = {"finished", "failed", "canceled", "timeout", "skipped"}


def git(*args):
    result = subprocess.run(["git", *args], capture_output=True, text=True)
    return result.stdout.strip() if result.returncode == 0 else None


def pushed_branch():
    """The current branch, once it is certain that Codemagic would build the same commit."""
    branch = git("branch", "--show-current") or sys.exit("error: Switch to a branch first.")
    remote = git("ls-remote", "origin", f"refs/heads/{branch}")
    if remote is None:
        sys.exit("error: Couldn't reach GitHub to check the branch.")
    if remote.split("\t")[0] != git("rev-parse", "HEAD"):
        sys.exit(f"error: {branch} is not the same on GitHub. Push or pull first: Codemagic builds what is there.")
    if git("status", "--porcelain"):
        print("warning: Your uncommitted changes are not in this build.")
    return branch


def call(method, path, body=None):
    request = urllib.request.Request(API + path, method=method, data=json.dumps(body).encode() if body else None, headers={
        "x-auth-token": os.environ["CODEMAGIC_API_TOKEN"], "Content-Type": "application/json", "User-Agent": "vuelo-ci"})
    with urllib.request.urlopen(request, timeout=30) as response:
        return json.load(response)["data"]


def status_of(build):
    """None when it can't be read right now: a new build is not found at first, and the network can drop."""
    try:
        return call("GET", f"/builds/{build}")["status"]
    except urllib.error.HTTPError as error:
        if error.code in (401, 403):
            sys.exit(f"error: Codemagic refused the token ({error.code}).")
    except OSError:
        pass
    return None


def main(workflow):
    app = os.environ["CODEMAGIC_APP_ID"]
    branch = pushed_branch()
    try:
        build = call("POST", f"/apps/{app}/builds", {"workflow_id": workflow, "branch": branch})["id"]
    except urllib.error.HTTPError as error:
        sys.exit(f"error: Codemagic did not start the build: {error.code} {error.read().decode(errors='replace')}")
    except OSError as error:
        sys.exit(f"error: Couldn't reach Codemagic: {error}")
    print(f"Started {workflow} on {branch}: https://codemagic.io/app/{app}/build/{build}", flush=True)

    last, unread = None, 0
    while last not in ENDED:
        time.sleep(POLL_SECONDS)
        status = status_of(build)
        unread = 0 if status else unread + 1
        if unread == 20:
            sys.exit("error: Couldn't read the build's status. It may still be running: open the link above.")
        if status and status != last:
            print(status, flush=True)
            last = status
    return 0 if last == "finished" else 1


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("Usage: scripts/codemagic.py WORKFLOW")
    try:
        sys.exit(main(sys.argv[1]))
    except KeyboardInterrupt:
        sys.exit("\nStopped watching. A build that has started goes on: cancel it on Codemagic.")
