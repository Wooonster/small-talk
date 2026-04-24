# PRD-04: Home Screen Widget

## Introduction

Add a medium-sized iOS home screen widget that shows a "Ticket to Talk" topic card — headline, suggested opener, and scene label — and deep-links into the Practice tab when tapped. The widget refreshes every 3 hours, rotating through the card catalogue deterministically. Users can also manually refresh it via the native long-press context menu. This gives Smalltalk a persistent presence on the home screen and creates a daily conversation-starter habit without requiring the user to open the app.

## Goals

- A medium widget is available in the iOS widget picker under the "Smalltalk" category.
- The widget shows one topic card (title + opener + scene) at a time.
- Tapping the widget opens the app directly to the Practice tab for that card.
- The widget auto-refreshes every 3 hours, cycling through different cards.
- Manual refresh is available via the system long-press → "Refresh" context menu (no extra code required — WidgetKit provides this natively once `reloadAllTimelines` is wired).
- The main app triggers a widget refresh whenever the user manually changes the active card.

## User Stories

### US-04-01: Add App Group and shared UserDefaults
**Description:** As a developer, I need the main app and the widget extension to share card data via an App Group so the widget can read the current card catalogue without bundling its own copy.

**Acceptance Criteria:**
- [ ] An App Group capability `group.com.smalltalk.shared` is added to the main app target in the Xcode project (manual step documented in PRD notes).
- [ ] `AppStore.persist()` writes the full `[TopicCard]` array (JSON-encoded) to `UserDefaults(suiteName: "group.com.smalltalk.shared")` under key `"Smalltalk.Cards.v1"`.
- [ ] A shared helper `SharedDefaults.swift` in a new `Smalltalk/Shared/` folder exposes:
  - `static let suiteName = "group.com.smalltalk.shared"`
  - `static func loadCards() -> [TopicCard]` — reads and decodes from the shared UserDefaults; falls back to `CardStore.shared.all` if missing.
- [ ] Typecheck passes.

### US-04-02: Create the WidgetKit extension target
**Description:** As a developer, I need a WidgetKit extension target in the Xcode project so the widget code compiles and is installable on device.

**Acceptance Criteria:**
- [ ] A new target `SmalltalkWidget` of type "Widget Extension" exists in the Xcode project.
- [ ] The extension's minimum deployment target matches the main app.
- [ ] The App Group capability `group.com.smalltalk.shared` is also added to the widget target.
- [ ] The widget extension links `SharedDefaults.swift` and `Models.swift` (or duplicates the minimal needed types — see Technical Considerations).
- [ ] The extension builds without errors.

### US-04-03: Implement the timeline provider
**Description:** As a developer, I want a `TimelineProvider` that produces one entry per 3-hour window so the widget displays a different card throughout the day.

**Acceptance Criteria:**
- [ ] `SmalltalkTimelineProvider: TimelineProvider` is defined in `SmalltalkWidget/Provider.swift`.
- [ ] `placeholder(in:)` returns a hard-coded entry using the first card.
- [ ] `getSnapshot(in:completion:)` returns the current time-bucket card.
- [ ] `getTimeline(in:completion:)` generates 8 entries (covering 24 hours) spaced 3 hours apart.
- [ ] Card selection per entry uses: `cards[timeIntervalSince1970 / (3*3600) % cards.count]` — deterministic, no randomness.
- [ ] Each `SmalltalkEntry` carries: `date: Date`, `card: TopicCard`, `tone: ToneStyle` (always `.natural` in v1).
- [ ] Timeline refresh policy is `.atEnd` (refetch after the last entry).
- [ ] Typecheck passes.

### US-04-04: Build the medium widget view
**Description:** As a user, I want the widget to look like a compact version of the ticket card so I immediately recognise it belongs to Smalltalk and can see the topic and opener at a glance.

**Acceptance Criteria:**
- [ ] `SmalltalkWidgetView` is defined in `SmalltalkWidget/WidgetView.swift`.
- [ ] Supported family: `.systemMedium` only.
- [ ] Layout (top to bottom, left to right):
  - **Top row**: "TICKET TO TALK" text badge (small, `mintDeep` background, `paper` text) on the left; scene route code (`card.scene.routeCode`) small muted text on the right.
  - **Title**: `card.title` in serif bold, 2 lines max, `ink`.
  - **Opener**: `"\"\(card.variant(for: .natural).opener)\""` in rounded semibold ~14pt, `ink.opacity(0.78)`, 2 lines max.
  - **Bottom row**: Scene title chip (small, `mintDeep` filled capsule, `paper` text) on the left; "Practice →" in small bold `mintDeep` on the right.
- [ ] Background: `TicketPalette.paper` with a subtle `LinearGradient` overlay matching the main card style.
- [ ] The entire widget is wrapped in a `Link(destination: URL(string: "smalltalk://practice/\(entry.card.id)")!)` so tapping any part deep-links to the app.
- [ ] `widgetURL` is also set to the same URL as a fallback.
- [ ] Widget display name: "Ticket to Talk". Description: "A daily small-talk opener on your home screen."
- [ ] Typecheck passes.

### US-04-05: Handle deep link in main app
**Description:** As a user, when I tap the widget I want the app to open directly on the Practice tab showing the card from the widget so I can start practising immediately.

**Acceptance Criteria:**
- [ ] `SmalltalkApp.swift` adds `.onOpenURL { url in ... }` to the `WindowGroup`.
- [ ] The handler parses URLs matching `smalltalk://practice/{cardID}`.
- [ ] On a valid URL: `store.focus(on: card, tab: .practice)` is called.
- [ ] On an invalid or unrecognised URL: the app opens normally with no crash.
- [ ] Typecheck passes.

### US-04-06: Trigger widget refresh from main app
**Description:** As a developer, I want the widget to refresh whenever the user changes the active card in the main app so the widget and the app stay in sync.

**Acceptance Criteria:**
- [ ] `import WidgetKit` is added to `AppStore.swift`.
- [ ] `AppStore.persist()` calls `WidgetCenter.shared.reloadAllTimelines()` after writing to UserDefaults.
- [ ] This ensures that when a user swipes to a new card, the widget picks it up on its next timeline fetch.
- [ ] Typecheck passes.

## Functional Requirements

- FR-1: Widget family is `.systemMedium` only — `.systemSmall` and `.systemLarge` are not supported in this PRD.
- FR-2: Card rotation is deterministic: `Int(Date().timeIntervalSince1970 / (3 * 3600)) % cards.count`.
- FR-3: Deep link URL scheme: `smalltalk://practice/{cardID}` where `cardID` is the card's `id` string.
- FR-4: URL scheme must be registered in the main app's `Info.plist` under `CFBundleURLTypes`.
- FR-5: `SharedDefaults.loadCards()` falls back to `CardStore.shared.all` if the shared UserDefaults key is empty (first launch before main app has ever run).
- FR-6: `WidgetCenter.shared.reloadAllTimelines()` is called from `AppStore.persist()` only (not from views directly).
- FR-7: The widget does not read or write `PracticeSession` data — it is display-only.

## Non-Goals

- No `.systemSmall` or `.systemLarge` widget families.
- No interactive flip animation inside the widget (iOS 17 interactive widgets are a future PRD).
- No configurable widget (user cannot choose which card to pin — rotation is automatic).
- No lock screen widget.
- No complications.

## Technical Considerations

- **Sharing Swift types with the widget**: The simplest approach is to add `Models.swift`, `CardStore.swift`, and `SharedDefaults.swift` to both the main app target and the widget extension target's "Target Membership" in Xcode. No separate framework is needed for v1.
- **App Group provisioning**: The App Group capability must be added manually in Xcode's "Signing & Capabilities" pane for both targets. It cannot be added via code. The PRD notes this as a manual step with instructions.
- **`card.variant(for:)`** is defined on `TopicCard` in `Models.swift` — already accessible once Models.swift is shared.
- **`WidgetCenter` import**: Only available in the main app target; the widget target does not need it.
- **URL scheme registration**: Add to `Info.plist`:
  ```xml
  <key>CFBundleURLTypes</key>
  <array>
    <dict>
      <key>CFBundleURLSchemes</key>
      <array><string>smalltalk</string></array>
    </dict>
  </array>
  ```

## Manual Setup Steps (not automatable via code)

1. In Xcode → main app target → Signing & Capabilities → "+ Capability" → App Groups → add `group.com.smalltalk.shared`.
2. Repeat for the `SmalltalkWidget` extension target.
3. Add `Models.swift`, `CardStore.swift`, `SharedDefaults.swift` to the `SmalltalkWidget` target membership.
4. Add `smalltalk` URL scheme to the main app's `Info.plist`.

## Success Metrics

- Widget appears in the iOS widget picker under "Smalltalk" after installing a build that includes the extension.
- Tapping the widget opens the app on the Practice tab showing the same card displayed in the widget.
- After 3 hours, a different card appears in the widget without any user action.
- After the user manually long-presses the widget and selects "Edit Widget" → "Refresh", the widget updates immediately.

## Open Questions

- Should the widget respect the user's selected tone (`store.selectedTone`) or always show the Natural variant? (Current answer: always Natural in v1, as tone is session-state in the app.)
- When the real Trending tab has live data, should a second "Trending" widget family be added? (Out of scope for this PRD.)
