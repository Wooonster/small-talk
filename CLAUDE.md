# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Building and running

This is a native SwiftUI iOS app. Full Xcode (not just Command Line Tools) is required to build and run.

1. Open `Smalltalk.xcodeproj` in Xcode.
2. Select an iPhone simulator target.
3. Press Run (⌘R).

Use `xcodebuild` for local validation:

```sh
xcodebuild -project Smalltalk.xcodeproj -scheme Smalltalk -sdk iphonesimulator -configuration Debug CODE_SIGNING_ALLOWED=NO build
xcodebuild -project Smalltalk.xcodeproj -scheme Smalltalk -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 17' test
```

The Web client is not on `main`. It lives on the `web` branch. Local auth lives on `auth-enabled`.

## Architecture

The app uses a single `@StateObject` store (`AppStore`) passed down as a plain parameter — not `@EnvironmentObject`. Every view receives `store: AppStore` directly.

**Core layer**

- `Models.swift` — value types: cards, practice sessions, saved state, `PersistedEnvelope`, `PersistenceSchema`.
- `Data/PersistenceStore.swift` — UserDefaults load/save, v1 → v2 migration, session caps, JSON export.
- `AppStore.swift` — `@MainActor ObservableObject` owning app state. Practice history is capped and can be resumed, deleted, or exported.
- `Data/CardStore.swift` / `Data/TrendingStore.swift` — catalogs from `shared/content/*.json`.
- `Theme.swift` — `TicketPalette` color constants and shared styling.
- `AuthStore.swift` and `Auth/` — local-first auth, Keychain sessions, mock + SQLite providers. Guest remains the default; sign-in is launched from Saved.

**Practice layer**

- `PracticeProvider.swift` — `PracticeProvider` protocol (`startSession`, `send`) with `MockPracticeProvider` and model-backed implementations.
- `Views/Practice/` — Practice UI split across `PracticeView`, voice stage, transcript, dock, and debug settings.

**Views** (`Views/`)

| File | Tab |
|---|---|
| `TodayView.swift` | Today — flippable card, swipe navigation |
| `ScenesView.swift` | Scenes — grid of `SceneType` contexts |
| `Practice/PracticeView.swift` | Practice — voice/text conversation against `PracticeProvider` |
| `SavedView.swift` | Saved — bookmarks, recent cards, practice resume/export/delete |
| `TicketCardView.swift` | Shared ticket-style card component used across tabs |

Tab selection and active card are both controlled through `AppStore` (`selectedTab`, `activeCardID`). Navigating to a card from any tab calls `store.focus(on:tab:)`. Opening a saved practice calls `store.resume(_:)`, which restores card, tone, and transcript.
