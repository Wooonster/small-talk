# PRD-03: Trending Tab

## Introduction

Add a "Trending" tab to the app that surfaces real-world conversation topics — things that are actually happening in the world right now and are natural fodder for small talk. In v1 topics are manually curated (hardcoded in `TrendingStore`), but the data model and store interface are designed so a live API (Twitter/X, Reddit, RSS) can be wired in later without touching the views. The tab uses a social-feed layout rather than the ticket-card metaphor, giving it a distinct visual identity that signals "current events" rather than "prepared scripts".

## Goals

- A fifth tab ("Trending") is visible in the tab bar with a chart-line icon.
- The tab displays a vertically-scrollable feed of trending conversation topics.
- Topics can be filtered by tag (e.g. "Tech", "Work", "Culture") via a horizontal chip rail.
- Each feed item can be tapped or expanded to reveal a suggested opener tied to that topic.
- The data model supports a future live-API swap with zero view changes.
- At least 8 seed topics are provided at launch covering a range of tags.

## User Stories

### US-03-01: Add TrendingTopic seed data to TrendingStore
**Description:** As a developer, I want `TrendingStore` populated with at least 8 realistic seed topics so the tab has meaningful content at launch.

**Acceptance Criteria:**
- [ ] `Smalltalk/Data/TrendingStore.swift` `all` array contains ≥ 8 `TrendingTopic` entries.
- [ ] Topics span at least 4 distinct tags (e.g. "Work", "Tech", "Culture", "Lifestyle").
- [ ] Each topic has a non-nil `suggestedOpener`.
- [ ] `publishedDate` values are realistic recent dates (within the last 2 weeks of the seed date).
- [ ] `sourceLabel` is `"Curated"` for all seed items.
- [ ] `TrendingStore.recent(limit: 20)` returns items sorted newest-first.
- [ ] `TrendingStore.topics(tagged:)` correctly filters by tag (case-sensitive exact match on `tags` array).
- [ ] Typecheck passes.

### US-03-02: Add Trending tab to ContentView
**Description:** As a user, I want a "Trending" tab in the bottom tab bar so I can reach the feed from anywhere in the app.

**Acceptance Criteria:**
- [ ] `AppTab` enum in `Models.swift` gains a `.trending` case.
- [ ] `ContentView` adds `TrendingView(store: store)` as the fourth tab (between Practice and Saved).
- [ ] Tab item label is "Trending", icon is `"chart.line.uptrend.xyaxis"`.
- [ ] `.tag(AppTab.trending)` is applied.
- [ ] Existing tab order: Today → Scenes → Practice → **Trending** → Saved.
- [ ] Typecheck passes.

### US-03-03: Build Trending feed view
**Description:** As a user, I want to scroll a vertically-stacked feed of trending topics so I can quickly scan what's relevant today.

**Acceptance Criteria:**
- [ ] New file `Smalltalk/Views/TrendingView.swift` is created.
- [ ] `TrendingView` accepts `store: AppStore`.
- [ ] A `TicketSectionTitle` header appears at the top: eyebrow "TRENDING", title "What people are talking about.", bodyText "".
- [ ] Below the header: a horizontal chip rail showing all unique tags across `TrendingStore.shared.all`, plus an "All" chip at the start.
- [ ] "All" is selected by default; selecting another tag filters the feed.
- [ ] The feed uses a `LazyVStack` of `TrendingCard` views (US-03-04).
- [ ] Feed shows `TrendingStore.shared.recent(limit: 20)` filtered by selected tag (or all if "All").
- [ ] Empty state (no topics for selected tag): plain text "Nothing trending here yet." centred in the feed area.
- [ ] Background is `TicketBackdrop`.
- [ ] Typecheck passes.

### US-03-04: Build TrendingCard component
**Description:** As a user, I want each trending topic displayed as a compact card with an expandable opener section so I can decide whether to read more before committing.

**Acceptance Criteria:**
- [ ] `TrendingCard` is a private struct in `TrendingView.swift`.
- [ ] Collapsed state shows:
  - Source badge (small capsule, e.g. "Curated") in `mintDeep` — top-left.
  - Headline text (serif bold, ~20pt) — prominent.
  - Teaser text (rounded medium, ~14pt, `ink.opacity(0.72)`) — 2 lines max.
  - Tags as small `TicketChip` instances (inactive style) in a horizontal row.
  - Relative date (e.g. "2 days ago") in small muted text — bottom-right.
  - A downward chevron button (`"chevron.down"`) — bottom-right, to expand.
- [ ] Tapping the chevron (or anywhere on the card) expands to show the `suggestedOpener` section:
  - Label "SUGGESTED OPENER" (eyebrow style, `mintDeep`, tracked).
  - Opener text in a rounded quote block with `coral` left border (3pt).
  - Chevron rotates 180° to indicate expanded state.
  - Animation: `.easeInOut(duration: 0.2)`.
- [ ] If `suggestedOpener` is nil the chevron is hidden and the card is not expandable.
- [ ] Card background: `TicketPalette.paper.opacity(0.9)`, cornerRadius 24, thin `mintDeep.opacity(0.13)` border.
- [ ] Typecheck passes.

## Functional Requirements

- FR-1: Tag filter state is `@State private var selectedTag: String?` in `TrendingView`; `nil` means "All".
- FR-2: `TrendingStore.shared.recent(limit:)` sorts by `publishedDate` descending.
- FR-3: `TrendingStore.topics(tagged:)` uses `topic.tags.contains(tag)` for filtering.
- FR-4: All unique tags for the chip rail are derived as `Array(Set(TrendingStore.shared.all.flatMap(\.tags))).sorted()` — always alphabetically ordered after "All".
- FR-5: `TrendingCard` expansion state is `@State private var isExpanded = false` inside the card — local, not stored in `AppStore`.
- FR-6: The tab does not write to `AppStore` in v1 — it is a pure read-only display.
- FR-7: `TrendingView` reads directly from `TrendingStore.shared` (not through `AppStore`) to demonstrate the store-as-DB pattern.

## Non-Goals

- No live API integration in this PRD — all data is static seed.
- No pagination or infinite scroll.
- No "save" or "bookmark" action on trending topics.
- No push navigation from a trending topic to a practice session (future feature).
- No personalisation or view-count tracking.

## Design Considerations

- The feed layout is intentionally different from the ticket card metaphor — no hanging stub, no 3D flip. It should read like a clean editorial feed.
- Tags use the existing `TicketChip` component (inactive style) for consistency.
- The `coral` left border on expanded openers echoes the same design used for the feedback summary card in `PracticeView` — a small design system touch.
- `sourceLabel` badge: `Text(topic.sourceLabel)` in a `Capsule` with `mintDeep.opacity(0.12)` fill and `mintDeep` text.

## Technical Considerations

- `TrendingStore` is already scaffolded in PRD-00. This PRD only fills in the seed data and builds the views.
- `TrendingTopic.publishedDate` is a `Date`. Use a `RelativeDateTimeFormatter` to produce "2 days ago" strings — create it as a `private let` in `TrendingView` to avoid re-creating per card.
- `AppTab.trending` must be added before `ContentView` can compile.

## Success Metrics

- A user landing on Trending can identify at least one topic to bring up in a real conversation within 10 seconds of opening the tab.
- Filtering by tag narrows the feed immediately with no delay.
- Expanding a card reveals a usable opener in under 1 tap.

## Open Questions

- When a live API is integrated, should stale (> 7 day old) curated items be hidden automatically, or should that be a separate PRD?
