#!/usr/bin/env python3
"""Makes the password every end-to-end test account is given, in Tests/.e2e-password.

git ignores the file. It is never printed; an existing one is kept.
"""
import os, pathlib, secrets, string

path = pathlib.Path(__file__).parent.parent / "Tests/.e2e-password"
kinds = [string.ascii_lowercase, string.ascii_uppercase, string.digits, "-_.!@#%+="]
if path.exists():
    print("Kept the password already in", path)
else:
    password = []
    while not all(set(password) & set(kind) for kind in kinds):
        password = [secrets.choice("".join(kinds)) for _ in range(32)]
    with os.fdopen(os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), "w") as file:
        file.write("".join(password))
    print("Wrote a new password to", path)
