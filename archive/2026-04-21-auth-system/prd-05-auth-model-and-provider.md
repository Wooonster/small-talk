# PRD-05: Auth Data Model + Provider Protocol

## Introduction

Establish the typed foundation for the login system. This PRD adds the auth-related value types and the `AuthProvider` protocol — no UI, no storage, no network. Subsequent PRDs (06 mock, 10 SQLite) plug implementations in behind this protocol, mirroring how `PracticeProvider` is already designed.

## Goals

- All auth value types live in `Models.swift` next to existing domain types.
- `AuthProvider` is a single protocol covering username+password, Sign in with Apple, and phone+SMS flows.
- Nothing in the app is wired yet — existing build and behavior are untouched.

## User Stories

### US-05-01: Add core auth models
**Description:** As a developer, I want strongly-typed auth value types so every later PRD reads and writes the same data shape.

**Acceptance Criteria:**
- [ ] `Models.swift` adds `UserAccount`:
  - `id: String`
  - `username: String?`
  - `phone: String?`
  - `appleUserID: String?`
  - `displayName: String?`
  - `createdAt: Date`
  - Conforms to `Identifiable`, `Codable`, `Hashable`.
- [ ] `Models.swift` adds `AuthSession`:
  - `userID: String`
  - `accessToken: String`
  - `refreshToken: String?`
  - `expiresAt: Date`
  - Conforms to `Codable`, `Hashable`.
- [ ] `Models.swift` adds `AuthState` enum with cases `.unknown`, `.guest`, `.signedIn(UserAccount)`. Conforms to `Equatable`.
- [ ] `Models.swift` adds `AuthError: LocalizedError` with cases `.cancelled`, `.invalidCredentials`, `.usernameTaken`, `.phoneInUse`, `.codeExpired`, `.codeIncorrect`, `.storage(String)`, `.unknown(String)`. Each case has a human-readable `errorDescription`.
- [ ] `Models.swift` adds `PhoneChallenge`:
  - `id: String`
  - `phone: String`
  - `expiresAt: Date`
  - Conforms to `Codable`, `Hashable`.
- [ ] Typecheck passes.

### US-05-02: Define AuthProvider protocol
**Description:** As a developer, I want one provider protocol covering every auth method in v1 so mock and SQLite implementations are interchangeable.

**Acceptance Criteria:**
- [ ] New file `Smalltalk/Auth/AuthProvider.swift` exists.
- [ ] `protocol AuthProvider` declares:
  - `func currentSession() async -> AuthSession?`
  - `func signUp(username: String, password: String, displayName: String?) async throws -> (UserAccount, AuthSession)`
  - `func signIn(username: String, password: String) async throws -> (UserAccount, AuthSession)`
  - `func signInWithApple(idToken: String, nonce: String, displayName: String?) async throws -> (UserAccount, AuthSession)`
  - `func startPhoneChallenge(phone: String) async throws -> PhoneChallenge`
  - `func verifyPhoneCode(challengeID: String, code: String, displayName: String?) async throws -> (UserAccount, AuthSession)`
  - `func refresh(_ session: AuthSession) async throws -> AuthSession`
  - `func signOut(_ session: AuthSession) async throws`
- [ ] No implementation is added in this PRD.
- [ ] Typecheck passes.

## Functional Requirements

- FR-1: All types are reference-free value types (structs/enums) except protocols.
- FR-2: No `import UIKit` or `SwiftUI` in this PRD — foundation types only.
- FR-3: `AuthError` string cases (`.storage`, `.unknown`) must not leak raw system error messages that contain PII; callers are responsible for redaction.

## Non-Goals

- No persistence.
- No UI.
- No wiring into `SmalltalkApp` or `ContentView`.

## Technical Considerations

- `AuthState` is the surface `AuthStore` will publish; keeping it in `Models.swift` lets both `AuthStore` (PRD-06) and `ContentView` (PRD-08) reference it without import contortions.
- `UserAccount.username` and `.phone` are both optional because Apple sign-in produces neither.
- Keep `AuthSession.accessToken` opaque — v1 uses locally-minted random tokens; later remote provider issues JWTs, same field.

## Out of Scope

- Keychain (PRD-06)
- SQLite (PRD-10)
- SMS delivery (PRD-10 / follow-up)
