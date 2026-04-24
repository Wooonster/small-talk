# PRD-00: Mock Data Layer

## Introduction

Centralise all static seed data into a `Smalltalk/Data/` folder where each file acts as a lightweight, protocol-backed data store. The folder replaces the current `SampleData.swift` and provides a consistent pattern for every data type — including future types like trending topics. The protocol boundary makes it straightforward to swap a store for a real network or database layer later without touching view or store code.

## Goals

- All seed data lives in one folder (`Smalltalk/Data/`) with one file per domain.
- Each store exposes a typed, query-capable interface rather than a bare array.
- `AppStore` and all views reference the store interface, not the raw seed array.
- The folder structure makes it obvious where to add new data types (e.g. `TrendingStore`).
- Zero behaviour change — existing cards, sessions, and persistence are unaffected.

## User Stories

### US-00-01: Create CardStore with protocol interface
**Description:** As a developer, I want a `CardStore` type that owns the full card catalogue and exposes typed query methods, so that callers never manipulate the raw array directly.

**Acceptance Criteria:**
- [ ] New file `Smalltalk/Data/CardStore.swift` exists.
- [ ] `CardStoreProtocol` is defined with:
  - `var all: [TopicCard] { get }`
  - `func card(id: String) -> TopicCard?`
  - `func cards(for scene: SceneType) -> [TopicCard]`
  - `func dailyCard(for date: Date) -> TopicCard`
- [ ] `CardStore: CardStoreProtocol` is a struct with `static let shared = CardStore()`.
- [ ] All 12 seed cards (currently in `SampleData.swift`) are moved verbatim into `CardStore.swift` as a private constant.
- [ ] `dailyCard(for:)` implements the same day-of-year deterministic algorithm currently in `AppStore.resolveDailyCard()`.
- [ ] Typecheck passes.

### US-00-02: Create TrendingStore scaffold
**Description:** As a developer, I want a `TrendingStore` file in place (even if empty) so that the Trending tab PRD can reference a real home for its data.

**Acceptance Criteria:**
- [ ] New file `Smalltalk/Data/TrendingStore.swift` exists.
- [ ] `TrendingTopic` struct is defined in `Models.swift`:
  - `id: String`
  - `headline: String`
  - `teaser: String`
  - `tags: [String]`
  - `sourceLabel: String`
  - `publishedDate: Date`
  - `suggestedOpener: String?`
  - Conforms to `Identifiable`, `Codable`, `Hashable`.
- [ ] `TrendingStore` struct has `static let shared`, `var all: [TrendingTopic]`, `func recent(limit: Int) -> [TrendingTopic]`, `func topics(tagged: String) -> [TrendingTopic]`.
- [ ] `all` is an empty array for now (seed data added in PRD-03).
- [ ] Typecheck passes.

### US-00-03: Wire AppStore to CardStore
**Description:** As a developer, I want `AppStore` to read cards from `CardStore.shared` so that there is one canonical source of truth.

**Acceptance Criteria:**
- [ ] `AppStore.cards` is initialised from `CardStore.shared.all` instead of `SeedContent.cards`.
- [ ] `AppStore.resolveDailyCard()` delegates to `CardStore.shared.dailyCard(for:)` and is simplified or removed.
- [ ] `AppStore.cards(for scene:)` delegates to `CardStore.shared.cards(for:)`.
- [ ] `SampleData.swift` is deleted from the project.
- [ ] The Xcode project file no longer references `SampleData.swift`.
- [ ] App builds and runs; all 12 cards appear in Today and Scenes tabs.
- [ ] Typecheck passes.

## Functional Requirements

- FR-1: `CardStoreProtocol` defines the contract; `CardStore` is the only conformer for now.
- FR-2: `CardStore.shared` is the single access point — no global free functions.
- FR-3: `dailyCard(for:)` uses `Calendar.current.ordinality(of: .day, in: .year, for: date)` to pick deterministically, matching the existing algorithm.
- FR-4: `TrendingStore.recent(limit:)` returns the first `limit` items sorted by `publishedDate` descending.
- FR-5: `TrendingStore.topics(tagged:)` filters `all` by `tags.contains(tag)`.
- FR-6: All seed card data (ids, titles, dialogues, rescue prompts, tone variants) must be byte-identical to the originals — no content changes in this PRD.

## Non-Goals

- No network layer, async loading, or Combine publishers in this PRD.
- No persistence changes — `AppStore` still writes to `UserDefaults` as before.
- No UI changes.
- No trending seed content (added in PRD-03).

## Technical Considerations

- The 12 seed cards use a private `makeCard(...)` and `toneSet(...)` helper pattern from `SampleData.swift`. Move those helpers as `private static func` into `CardStore.swift`.
- `TrendingTopic.publishedDate` is a `Date` — when encoding/decoding use ISO 8601 via `JSONDecoder.dateDecodingStrategy = .iso8601` (relevant if persisted later).
- Keep `CardStore` and `TrendingStore` as value types (`struct`) with a `static let shared` to avoid forcing reference semantics before a real DB is needed.

## Success Metrics

- Zero behaviour regression: card catalogue, daily card selection, and persistence all work identically after the refactor.
- `SampleData.swift` is fully removed with no dangling references.
- A new data type can be added by creating one new file in `Smalltalk/Data/` without touching any existing file.

## Open Questions

- None — scope is a pure refactor of existing content.
