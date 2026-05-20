# Smalltalk iOS MVP

Smalltalk is a SwiftUI iOS app prototype built around a ticket-style card interaction for low-pressure social openers. The current MVP includes:

- A `Today` tab with a flippable small talk card and swipe navigation
- A `Scenes` tab for browsing topic cards by context
- A `Practice` tab backed by a mock conversation provider
- A `Saved` tab for bookmarks, recent cards, and recent practice

## Project notes

- The repository was bootstrapped manually from an empty folder because `xcodegen` and `tuist` were not available in the environment.
- The project builds with full Xcode via `xcodebuild` or Xcode.app.
- The app persists bookmarks and recent activity locally with `UserDefaults`.

## Auth storage

- Local auth uses a SQLite database at `Application Support/smalltalk_auth.sqlite`.
- The current schema is `user_version = 1`.
- The `users` table stores local username, phone, and Apple account identifiers with PBKDF2 password hashes and salts where applicable.
- The `phone_challenges` table stores temporary phone verification challenges with hashed codes, expiry timestamps, and attempt counts.
- In DEBUG builds, set `SMALLTALK_USE_MOCK_AUTH=1` in the scheme environment to force `MockAuthProvider`.
- Development SMS codes are printed and the latest code is written to `Application Support/smalltalk_sms_log.txt`.
- Apple ID tokens are decoded to read the JWT `sub` claim without signature verification in v1.

## Open in Xcode

1. Install or select full Xcode.
2. Open `/Users/wonster/Documents/VibeCoding/smalltalk/Smalltalk.xcodeproj`.
3. Choose an iPhone simulator and run.
