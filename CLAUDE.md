# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Building and running

This is a native SwiftUI iOS app. Full Xcode (not just Command Line Tools) is required to build and run.

1. Open `Smalltalk.xcodeproj` in Xcode.
2. Select an iPhone simulator target.
3. Press Run (⌘R).

There is no dedicated CI script, no Swift Package Manager dependencies, and no test suite yet. Use `xcodebuild` directly for local validation.

## Architecture

The app uses a single `@StateObject` store (`AppStore`) passed down as a plain parameter — not `@EnvironmentObject`. Every view receives `store: AppStore` directly.

**Core layer**

- `Models.swift` — all value types: cards, practice sessions, saved state, auth models, and shared enums.
- `AppStore.swift` — `@MainActor ObservableObject` owning app state. Persists `SavedState` and `PracticeSession` history to user-scoped `UserDefaults` keys via `PersistedEnvelope` (JSON-encoded).
- `Data/CardStore.swift` — the static card catalog loaded at startup.
- `Theme.swift` — `TicketPalette` color constants and any shared styling.
- `AuthStore.swift` and `Auth/` — local-first auth state, Keychain session storage, mock auth, and SQLite-backed auth.

**Practice layer**

- `PracticeProvider.swift` — `PracticeProvider` protocol with two async methods (`startSession`, `send`). Currently only `MockPracticeProvider` is implemented; a real AI provider would conform to this protocol.

**Views** (`Views/`)

| File | Tab |
|---|---|
| `TodayView.swift` | Today — flippable card, swipe navigation |
| `ScenesView.swift` | Scenes — grid of `SceneType` contexts |
| `PracticeView.swift` | Practice — chat-style conversation against `PracticeProvider` |
| `SavedView.swift` | Saved — bookmarks, recent cards, recent sessions |
| `TicketCardView.swift` | Shared ticket-style card component used across tabs |

Auth entry views live under `Views/Auth/`. The app remains guest-first; sign-in is launched from the Saved tab instead of blocking first launch.

Tab selection and active card are both controlled through `AppStore` (`selectedTab`, `activeCardID`). Navigating to a card from any tab calls `store.focus(on:tab:)`, which updates both and resets practice context.
