# PRD-07: Auth UI — Sign In / Sign Up / Phone / Guest

## Introduction

Build the SwiftUI screens that drive `AuthStore`. All screens live under `Smalltalk/Views/Auth/`. The aesthetic matches the existing ticket language (`TicketPalette`, rounded 28, paper surfaces, mintDeep accents). No routing yet — screens are self-contained and invoked via previews or from PRD-08.

## Goals

- A root screen offers all three sign-in methods plus a guest fallback.
- Username and phone flows work end-to-end against `AuthStore` (currently mock).
- Visual language is consistent with `TicketCardView` / `ScenesView` (no stock-iOS form chrome).

## User Stories

### US-07-01: AuthRootView
**Description:** As a user, I want a single welcoming screen that shows me every way to continue.

**Acceptance Criteria:**
- [ ] New file `Smalltalk/Views/Auth/AuthRootView.swift`.
- [ ] Contents (top to bottom): app logo/eyebrow, headline "Ticket to Talk", short tagline, primary `SignInWithAppleButton`, secondary "Continue with Username" button, secondary "Continue with Phone" button, tertiary "Continue as Guest" button.
- [ ] Guest button calls `authStore.continueAsGuest()` and dismisses.
- [ ] Username / Phone buttons navigate (push in an internal `NavigationStack`) to `UsernameSignInView` / `PhoneSignInView`.
- [ ] Background uses `TicketPalette.paper`. Primary buttons use `TicketPalette.mintDeep` fill.
- [ ] Typecheck passes.

### US-07-02: UsernameSignInView
**Description:** As a returning user with a username, I want to sign in.

**Acceptance Criteria:**
- [ ] New file `Smalltalk/Views/Auth/UsernameSignInView.swift`.
- [ ] Fields: username (`.textContentType(.username)`, autocapitalize off), password (`SecureField`).
- [ ] "Sign in" button disabled until both fields non-empty; shows progress when `authStore.isBusy`.
- [ ] Calls `await authStore.signIn(username:password:)`; on `.signedIn` dismisses the enclosing sheet.
- [ ] Inline error banner reads `authStore.lastError?.errorDescription`.
- [ ] Footer: "No account? Create one." pushes `UsernameSignUpView`.
- [ ] Typecheck passes.

### US-07-03: UsernameSignUpView
**Description:** As a new user, I want to create an account with a username and password.

**Acceptance Criteria:**
- [ ] New file `Smalltalk/Views/Auth/UsernameSignUpView.swift`.
- [ ] Fields: username (min 3 chars, `[a-zA-Z0-9_]`), password (min 8 chars), confirm password, optional display name.
- [ ] Client-side validation shows inline messages (non-blocking until submit).
- [ ] "Create account" button calls `authStore.signUp(username:password:displayName:)`.
- [ ] On success dismisses to the app.
- [ ] Typecheck passes.

### US-07-04: PhoneSignInView
**Description:** As a user, I want to sign in with my phone number by entering a code.

**Acceptance Criteria:**
- [ ] New file `Smalltalk/Views/Auth/PhoneSignInView.swift`.
- [ ] Two-step layout inside one view:
  - Step 1: phone number (`.keyboardType(.phonePad)`, `.textContentType(.telephoneNumber)`). "Send code" calls `authStore.startPhoneChallenge(phone:)` and stores the returned `PhoneChallenge`.
  - Step 2: 6-digit code field (monospaced, `.oneTimeCode` content type). "Verify" calls `authStore.verifyPhoneCode(challengeID:code:displayName:nil)`.
- [ ] A "Resend code" button is visible in step 2 and re-runs step 1.
- [ ] A "Change number" link returns to step 1.
- [ ] Inline error banner on failures.
- [ ] Typecheck passes.

### US-07-05: SignInWithAppleButton wrapper
**Description:** As a developer, I want one `View` that wraps `AuthenticationServices` so every entry point looks the same.

**Acceptance Criteria:**
- [ ] New file `Smalltalk/Views/Auth/SignInWithAppleButton.swift`.
- [ ] `struct SignInWithAppleButton: View` that uses Apple's native button style (`SignInWithAppleButtonBridge` via `UIViewRepresentable` if needed).
- [ ] Generates a cryptographic nonce (`SHA256` of a random 32-byte value) on each tap.
- [ ] On success, calls `authStore.signInWithApple(idToken:nonce:displayName:)` with the raw nonce (unhashed) and the identity token from `ASAuthorizationAppleIDCredential`.
- [ ] On failure other than `.canceled`, sets `authStore.lastError = .unknown(description)`.
- [ ] Typecheck passes.

### US-07-06: Shared error banner + loading overlay
**Description:** As a user, I want consistent inline feedback across every auth screen.

**Acceptance Criteria:**
- [ ] New file `Smalltalk/Views/Auth/AuthComponents.swift`.
- [ ] `AuthErrorBanner(error: AuthError)` — mint-bordered paper card with icon + message.
- [ ] `AuthLoadingOverlay()` — semi-transparent paper overlay with a `ProgressView`; used via `.overlay { if authStore.isBusy { … } }`.
- [ ] Typecheck passes.

## Functional Requirements

- FR-1: Every auth screen accepts `@ObservedObject var authStore: AuthStore` as a plain parameter (do not adopt `@EnvironmentObject` — matches project convention).
- FR-2: No direct calls to `AuthProvider` from views — only through `AuthStore`.
- FR-3: No `NavigationStack` above `AuthRootView` is created here; PRD-08 hosts it.

## Non-Goals

- Routing into the app (PRD-08).
- Entitlements changes (PRD-08 adds Sign in with Apple capability).
- Persistence tweaks (PRD-09).

## Technical Considerations

- Keep keyboard dismissal consistent with PRD-01's fix: apply `.scrollDismissesKeyboard(.interactively)` where forms are inside a `ScrollView`, and `.onTapGesture` on the container to dismiss.
