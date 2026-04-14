# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Building and running

This is a native SwiftUI iOS app. Full Xcode (not just Command Line Tools) is required to build and run.

1. Open `Smalltalk.xcodeproj` in Xcode.
2. Select an iPhone simulator target.
3. Press Run (⌘R).

There is no `xcodebuild` CI script, no Swift Package Manager dependencies, and no test suite yet.

## Architecture

The app uses a single `@StateObject` store (`AppStore`) passed down as a plain parameter — not `@EnvironmentObject`. Every view receives `store: AppStore` directly.

**Core layer**

- `Models.swift` — all value types: `TopicCard`, `ToneVariant`, `DialogueTurn`, `PracticeSession`, `PracticeMessage`, `SavedState`, `PersistedEnvelope`, and the enums (`SceneType`, `ToneStyle`, `DifficultyLevel`, `DialogueSpeaker`, `PracticeRole`).
- `AppStore.swift` — `@MainActor ObservableObject` owning all mutable state. Persists `SavedState` and `PracticeSession` history to `UserDefaults` under key `Smalltalk.PersistedEnvelope.v1` via `PersistedEnvelope` (JSON-encoded).
- `SampleData.swift` — `SeedContent.cards` is the static card catalog loaded at startup.
- `Theme.swift` — `TicketPalette` color constants and any shared styling.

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

Tab selection and active card are both controlled through `AppStore` (`selectedTab`, `activeCardID`). Navigating to a card from any tab calls `store.focus(on:tab:)`, which updates both and resets practice context.
