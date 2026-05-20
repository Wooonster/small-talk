# PRD-08: Auth Entry Point + Root Routing

## Introduction

Wire `AuthStore` into the app without gating launch. Guest mode remains the default — the app opens into the existing 5-tab UI immediately. Sign-in is reachable from the Saved tab as a full-screen sheet presenting `AuthRootView` (PRD-07). Adds the Xcode entitlement for Sign in with Apple.

## Goals

- `AuthStore` is owned by `SmalltalkApp` and passed as a plain parameter into the view tree alongside `AppStore`.
- Launch goes straight to Today — no gate, no splash blocking content for returning users.
- Saved tab has one place that shows account state and the sign-in / sign-out affordance.
- Sign in with Apple is enabled in the project entitlements.

## User Stories

### US-08-01: Inject AuthStore at app entry
**Description:** As a developer, I want `AuthStore` created once and threaded through views the same way `AppStore` is.

**Acceptance Criteria:**
- [ ] `SmalltalkApp` owns `@StateObject private var authStore = AuthStore(provider: AuthProviderFactory.make())`.
  - In this PRD, `AuthProviderFactory.make()` may return `MockAuthProvider()`; PRD-10 replaces it with the SQLite implementation.
- [ ] On first render, `.task { await authStore.bootstrap() }` runs.
- [ ] `ContentView(store: appStore, authStore: authStore)` is the root view.
- [ ] Typecheck passes.

### US-08-02: Non-blocking state routing
**Description:** As a user, I want the app to open immediately; auth state resolution must not block the first frame.

**Acceptance Criteria:**
- [ ] `ContentView` takes `authStore: AuthStore` and branches:
  - `.unknown` → the existing 5-tab UI is shown treated as guest (do not show a splash; bootstrap is typically sub-second).
  - `.guest`, `.signedIn` → the existing 5-tab UI.
- [ ] No full-screen cover / gate is presented purely because of auth state.
- [ ] Widget deep-link into Practice works for every state.
- [ ] Typecheck passes.

### US-08-03: Account row in Saved tab
**Description:** As a user, I want to see my account state and get to sign-in/sign-out from Saved.

**Acceptance Criteria:**
- [ ] `SavedView` accepts `authStore: AuthStore`.
- [ ] A new top section `AccountRow` shows:
  - Guest: label "Guest mode", button "Sign in or create account" → sets `@State showingAuthSheet = true`.
  - Signed-in (username): "Signed in as @\(username)".
  - Signed-in (phone): masked phone (e.g. `+86 •••• 1234`).
  - Signed-in (Apple, no username/phone): `displayName` or "Apple user".
  - A "Sign out" button on the right that calls `authStore.signOut()`.
- [ ] Row uses `TicketPalette.paper` surface, mintDeep border.
- [ ] Typecheck passes.

### US-08-04: Present AuthRootView as full-screen sheet
**Description:** As a user, tapping the sign-in CTA opens the auth screens without losing my place in the app.

**Acceptance Criteria:**
- [ ] `SavedView` attaches `.fullScreenCover(isPresented: $showingAuthSheet) { NavigationStack { AuthRootView(authStore: authStore, onFinished: { showingAuthSheet = false }) } }`.
- [ ] `AuthRootView` exposes an `onFinished: () -> Void` closure.
- [ ] Every terminal state (sign-in success, sign-up success, `continueAsGuest`) calls `onFinished`.
- [ ] Cancelling the sheet (swipe down) also dismisses — guest state is unchanged.
- [ ] Typecheck passes.

### US-08-05: Enable Sign in with Apple capability
**Description:** As a developer, I want the project entitlement set so the Apple button works on device.

**Acceptance Criteria:**
- [ ] `Smalltalk/Smalltalk.entitlements` contains key `com.apple.developer.applesignin` with value `[ "Default" ]`.
- [ ] The Xcode target Capabilities section shows "Sign in with Apple" enabled (manual step — documented in the PRD notes inside the file).
- [ ] Debug build runs on simulator without crashing when the Apple button is rendered (full verification happens on device).

## Functional Requirements

- FR-1: `AuthStore` is still a plain-parameter injection (no `EnvironmentObject`).
- FR-2: Bootstrapping is asynchronous and non-blocking.
- FR-3: Any tab can be deep-linked into by the widget regardless of auth state.

## Non-Goals

- SQLite provider wiring (PRD-10).
- User-scoped persistence (PRD-09) — signed-in users in this PRD still temporarily share the existing storage key; PRD-09 fixes that.
