# Appwrite setup

Appwrite handles authentication only; the app has no database tables. The project's endpoint and ID are in
`vuelo/Services/AppwriteConfig.swift`. If either is empty, a placeholder that accepts any sign in is used.

1. In the Appwrite console, add an Apple platform with the bundle ID `com.utopia.vuelo`.
2. In Auth settings, keep **Email/Password** on.
3. Sign in with Apple: open the Apple provider, turn on **Native sign-in** and add the bundle ID.
   In Xcode, add the **Sign in with Apple** capability to the app target (needs a paid developer account).
4. Password reset: host a page that completes the recovery, add its domain as a web platform, and set
   `recoveryURL`.

Never put an API key in the app.

## End-to-end tests

`Tests/UI/AuthE2ETests.swift` signs up and signs in against the real project. They are skipped unless asked for:

```sh
TEST_RUNNER_E2E=1 xcodebuild test -project vuelo.xcodeproj -scheme vuelo \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' \
  -only-testing:vueloUITests/AuthE2ETests
```

Each run leaves one `e2e-…@example.com` account. `scripts/delete-e2e-users.py` lists and deletes them.
Sign in with Apple and password reset are not covered.
