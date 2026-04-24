# PRD-02: Scenes Tab Redesign

## Introduction

The current Scenes tab uses a horizontal chip rail to filter cards — it works but feels flat and doesn't communicate the richness of each scene context. This PRD redesigns the tab into a two-level grid interface: a root screen of visual scene tiles (like App Store categories), each tapping through to a push-navigated detail screen listing that scene's cards. The redesign makes the Scenes tab feel intentional, browsable, and visually distinct from the Today tab.

## Goals

- The root Scenes screen presents all 6 scenes as large, recognisable tiles in a 2-column grid.
- Each tile communicates the scene at a glance: icon, title, subtitle snippet, and card count.
- Tapping a tile navigates forward (push) to a scene detail screen.
- The scene detail screen lists all cards for that scene and lets the user jump to a card in the Today tab.
- The visual language (palette, rounded corners, ticket motif) stays consistent with the rest of the app.

## User Stories

### US-02-01: Add symbol property to SceneType
**Description:** As a developer, I need each `SceneType` to know its SF Symbol name so the grid tiles can render an icon without any view-level switch statements.

**Acceptance Criteria:**
- [ ] `SceneType` in `Models.swift` has a new computed property `var symbol: String`.
- [ ] Mappings:
  - `.office` → `"briefcase.fill"`
  - `.cafe` → `"cup.and.saucer.fill"`
  - `.party` → `"party.popper.fill"`
  - `.firstMeet` → `"person.2.fill"`
  - `.dating` → `"heart.fill"`
  - `.travel` → `"airplane"`
- [ ] Typecheck passes.

### US-02-02: Build scene grid root screen
**Description:** As a user, I want to see all 6 scenes as large tiles on the Scenes tab so I can immediately understand what contexts are available and tap into the one I need.

**Acceptance Criteria:**
- [ ] `ScenesView` is wrapped in a `NavigationStack`.
- [ ] The current horizontal chip rail and card list are removed.
- [ ] A `LazyVGrid` with 2 equally-sized columns replaces them.
- [ ] Each grid tile (`SceneTileView`) shows:
  - SF Symbol icon (size ~36pt, `TicketPalette.mintDeep`)
  - Scene title (bold, rounded, ~17pt)
  - Scene subtitle (medium, ~13pt, `ink.opacity(0.7)`, 2 lines max)
  - Card count badge (e.g. "2 topics") in small print, `mintDeep.opacity(0.65)`
- [ ] Tiles have a `TicketPalette.paper` rounded-rectangle background (cornerRadius 28) with a thin `mintDeep.opacity(0.14)` stroke border and a light shadow.
- [ ] Tapping a tile navigates to `SceneDetailView` (US-02-03).
- [ ] The `TicketSectionTitle` header ("Pick the room before the line.") is retained above the grid.
- [ ] Typecheck passes.

### US-02-03: Build scene detail screen
**Description:** As a user, after tapping a scene tile I want to see all the small-talk cards for that scene listed clearly so I can choose one and go practice it.

**Acceptance Criteria:**
- [ ] New file `Smalltalk/Views/SceneDetailView.swift` is created.
- [ ] `SceneDetailView` accepts `store: AppStore` and `scene: SceneType`.
- [ ] The screen title (NavigationStack `.navigationTitle`) is the scene's `title` string.
- [ ] A `TicketSectionTitle` eyebrow/subtitle uses `scene.routeCode` as eyebrow and `scene.subtitle` as body text.
- [ ] Each card is displayed as a `TicketSnippetCard` (the existing reusable component).
- [ ] Tapping a card calls `store.focus(on: card, tab: .today)` — same behaviour as before.
- [ ] The screen uses `TicketBackdrop` as background.
- [ ] Typecheck passes.

## Functional Requirements

- FR-1: `ScenesView` must wrap its content in a `NavigationStack` (not rely on a parent stack) so it is self-contained.
- FR-2: The grid uses `LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16)`.
- FR-3: `SceneTileView` is a private struct inside `ScenesView.swift` (not a separate file) since it is only used there.
- FR-4: The card count badge reads `"\(store.cards(for: scene).count) topic"` with correct pluralisation: use `"topic"` for 1, `"topics"` for 0 or 2+.
- FR-5: `SceneDetailView` is a separate file because it is a distinct screen pushed onto the navigation stack.
- FR-6: Navigation title display mode is `.inline` to keep the header compact.
- FR-7: No scene filter state is persisted — the grid always shows all 6 scenes.

## Non-Goals

- No search or text filter on scenes or cards.
- No swipe-to-delete or reordering of scene tiles.
- No scene tile images or custom illustrations (icons only in v1).
- No animation on the grid tile beyond the standard SwiftUI press feedback.

## Design Considerations

- Tile height: let the grid be square-ish — use `.aspectRatio(1, contentMode: .fill)` on each tile so the 2-column grid produces consistently square cells.
- Icon placement: centred vertically in the top half; text anchored to the bottom half of the tile.
- Reuse `TicketBackdrop` as the full-screen background (already the pattern on all other tabs).
- `TicketSnippetCard` already handles the saved/unsaved icon — pass `store.isSaved(card)` as before.

## Technical Considerations

- `NavigationStack` replaces `NavigationView` (deprecated). Requires iOS 16+, which the app already targets in practice.
- `LazyVGrid` renders tiles lazily — with only 6 tiles there is no performance concern.
- `store.cards(for:)` after PRD-00 delegates to `CardStore.shared.cards(for:)` — no change needed here.

## Success Metrics

- A new user landing on the Scenes tab immediately understands there are 6 scene categories without needing to read instructions.
- Navigating from a scene tile to a card and then to the Today tab takes 2 taps.
- The redesigned tab contains no horizontal scroll on the root screen (all tiles visible at once).

## Open Questions

- None.
