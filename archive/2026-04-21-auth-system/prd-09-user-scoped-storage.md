# PRD-09: User-Scoped Persistence Migration

## Introduction

Today `AppStore` persists `SavedState` (bookmarks, recent cards, recent practice sessions) under a single device-wide UserDefaults key. Once multiple users can sign in on the same device, this leaks data between accounts. This PRD rescopes the key by user id, adds a rebind step on auth-state changes, and runs a one-time legacy migration so current users keep their data inside the guest namespace.

## Goals

- Each user id gets its own persisted envelope.
- Guest state is preserved across sign-in/sign-out cycles.
- Existing users' data migrates to the guest namespace on first launch after update, without loss.

## User Stories

### US-09-01: Per-user persistence keys
**Description:** As a developer, I want the persistence key to include the user id so users don't share storage.

**Acceptance Criteria:**
- [ ] `AppStore.persistenceKey(for userID: String?) -> String` returns `"Smalltalk.PersistedEnvelope.v1.\(userID ?? "guest")"`.
- [ ] `AppStore` stores an internal `currentUserID: String?` (default `nil` = guest).
- [ ] `persist()` writes to `persistenceKey(for: currentUserID)`.
- [ ] `load()` reads from `persistenceKey(for: currentUserID)`.
- [ ] Typecheck passes.

### US-09-02: rebind(to:) reloads state
**Description:** As a user switching accounts, I want my own data to appear and the other account's data to disappear instantly.

**Acceptance Criteria:**
- [ ] `AppStore.rebind(to userID: String?)`:
  - Persists current in-memory state under the old key.
  - Sets `currentUserID = userID`.
  - Calls `load()` to populate state from the new key (or resets to defaults if nothing exists).
  - Resets transient UI state: `selectedTab = .today`, `activeCardID` recomputed from new daily card, practice-session scratchpad cleared.
- [ ] Typecheck passes.

### US-09-03: Subscribe to AuthStore.userIDChanged
**Description:** As a developer, I want `AppStore` to react to auth changes without `AuthStore` knowing about `AppStore`.

**Acceptance Criteria:**
- [ ] `AppStore` gains an initializer variant that accepts an `AnyPublisher<String?, Never>` for `userIDChanged`, or a dedicated `bind(to: AuthStore)` method.
- [ ] The subscription is stored in a `Set<AnyCancellable>` owned by `AppStore`.
- [ ] `SmalltalkApp` calls `appStore.bind(to: authStore)` after both are constructed.
- [ ] Typecheck passes.

### US-09-04: One-time legacy migration
**Description:** As an existing user updating from a pre-auth build, I want my bookmarks and history preserved under guest.

**Acceptance Criteria:**
- [ ] Pure helper: `static func migrateLegacyIfNeeded(defaults: UserDefaults = .standard)`.
- [ ] Behavior:
  - If `Smalltalk.PersistedEnvelope.v1.legacyMigrated` is `true`, return immediately.
  - Else, if `Smalltalk.PersistedEnvelope.v1` exists, copy it to `Smalltalk.PersistedEnvelope.v1.guest` (only if guest key is empty; do not overwrite).
  - Delete the legacy key.
  - Set `legacyMigrated = true`.
- [ ] Called once at `AppStore.init()` before `load()`.
- [ ] Idempotent — a second call is a no-op.
- [ ] Helper does not touch Keychain, SQLite, or the widget shared defaults.
- [ ] Typecheck passes.

### US-09-05: Widget shared defaults untouched
**Description:** As a developer, I want the home-screen widget to keep working identically across auth states.

**Acceptance Criteria:**
- [ ] `SharedDefaults.swift` (widget app-group bridge) is unchanged.
- [ ] The widget reads the card catalogue only, not `SavedState`.
- [ ] Manual verification: install, bookmark a card as guest, add a home-screen widget, sign in as a new user, confirm widget still renders cards and deep-links into Practice.

## Functional Requirements

- FR-1: No plain-text user ids are written to analytics/log files (we have none today — just a guardrail).
- FR-2: The rebind step must not reset the current `selectedTab` if the user simply signs out and back in as the same account id (use `guard oldUserID != newUserID else { return }`).

## Non-Goals

- Server sync (future).
- Deleting a user's data when an account is removed (future; out of v1).
