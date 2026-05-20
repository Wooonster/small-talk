# PRD-06: Mock Auth Provider + Keychain + AuthStore

## Introduction

With the protocol from PRD-05 in place, add the minimum plumbing to exercise it: a Keychain wrapper, a `SessionStore` that persists `AuthSession` across launches, a `MockAuthProvider` that implements every protocol method in-memory, and an `AuthStore` `ObservableObject` that the UI will bind to in PRD-07/08. No user-facing screens yet.

## Goals

- Every protocol method from PRD-05 has a working mock.
- Sessions round-trip through Keychain across app relaunches.
- `AuthStore.state` is the single source of truth for auth.
- DEBUG builds default to the mock; the factory picks RELEASE providers in PRD-10.

## User Stories

### US-06-01: Keychain wrapper
**Description:** As a developer, I want a tiny Keychain helper so sessions (and future secrets) are stored in the platform secure store.

**Acceptance Criteria:**
- [ ] New file `Smalltalk/Auth/Keychain.swift`.
- [ ] `enum Keychain` with static methods:
  - `static func saveData(_ data: Data, service: String, account: String) throws`
  - `static func readData(service: String, account: String) throws -> Data?`
  - `static func deleteData(service: String, account: String) throws`
- [ ] Uses `kSecClassGenericPassword`; overwrites on duplicate via `SecItemUpdate` fallback.
- [ ] Throws a typed error (new `enum KeychainError: Error`) wrapping the `OSStatus`.
- [ ] Typecheck passes.

### US-06-02: SessionStore persists AuthSession
**Description:** As a developer, I want `AuthSession` written to Keychain as JSON so users stay signed in across launches.

**Acceptance Criteria:**
- [ ] New file `Smalltalk/Auth/SessionStore.swift`.
- [ ] `struct SessionStore` with:
  - `static let service = "com.smalltalk.auth"`
  - `static let account = "session"`
  - `static func load() -> AuthSession?` — returns nil on any decode/keychain error.
  - `static func save(_ session: AuthSession) throws`
  - `static func clear() throws`
- [ ] Uses `JSONEncoder`/`JSONDecoder` with ISO8601 dates.
- [ ] Typecheck passes.

### US-06-03: MockAuthProvider
**Description:** As a developer, I want an in-memory provider seeded with a demo user so UI and flow work end-to-end without SQLite.

**Acceptance Criteria:**
- [ ] New file `Smalltalk/Auth/MockAuthProvider.swift`.
- [ ] `final class MockAuthProvider: AuthProvider` with thread-safe internal storage (actor or `DispatchQueue` — choose actor).
- [ ] Seeded user: `username: "demo"`, `password: "password"`, `displayName: "Demo User"`.
- [ ] `startPhoneChallenge` returns a challenge with id `"mock-challenge"`, `expiresAt` = now + 5 min. `verifyPhoneCode` accepts code `"000000"` for any phone; creates a new user on first verify.
- [ ] `signInWithApple` accepts any non-empty `idToken`; looks up by `appleUserID`, creating a user if absent.
- [ ] All methods add a 300 ms artificial delay via `Task.sleep`.
- [ ] `refresh` returns a new session with `expiresAt` = now + 1 h.
- [ ] `signOut` is a no-op for the mock beyond clearing in-memory session refs.
- [ ] Duplicate username on `signUp` throws `AuthError.usernameTaken`.
- [ ] Wrong password on `signIn` throws `AuthError.invalidCredentials`.
- [ ] Typecheck passes.

### US-06-04: AuthStore
**Description:** As a developer, I want a single `ObservableObject` the UI binds to so state transitions are centralised.

**Acceptance Criteria:**
- [ ] New file `Smalltalk/AuthStore.swift`.
- [ ] `@MainActor final class AuthStore: ObservableObject`:
  - `@Published private(set) var state: AuthState = .unknown`
  - `@Published private(set) var isBusy: Bool = false`
  - `@Published var lastError: AuthError?`
  - `let userIDChanged = PassthroughSubject<String?, Never>()` — emits new `UserAccount.id` or `nil` for guest.
  - `init(provider: AuthProvider)`
- [ ] Methods: `bootstrap() async`, `signIn(username:password:)`, `signUp(username:password:displayName:)`, `signInWithApple(idToken:nonce:displayName:)`, `startPhoneChallenge(phone:) -> PhoneChallenge`, `verifyPhoneCode(challengeID:code:displayName:)`, `continueAsGuest()`, `signOut()`.
- [ ] `bootstrap()` reads `SessionStore.load()`; if present, sets `.signedIn(account)` (account is recovered from the session's `userID` by asking the provider — see PRD-10 for real lookup; for this PRD, synthesize a `UserAccount` with the known id when the mock is active).
- [ ] Every successful auth call calls `SessionStore.save` and publishes on `userIDChanged`.
- [ ] `signOut` calls provider, clears Keychain, sets `.guest`, publishes `nil` on `userIDChanged`.
- [ ] Errors are caught and assigned to `lastError` instead of propagating.
- [ ] Typecheck passes.

## Functional Requirements

- FR-1: `AuthStore` never touches the DB or network directly — only through its injected `AuthProvider`.
- FR-2: Keychain writes happen exclusively inside `SessionStore` and `AuthStore.signOut`.
- FR-3: DEBUG builds may instantiate `MockAuthProvider()` by default in previews; production instantiation happens in PRD-10's factory.

## Non-Goals

- No UI (PRD-07).
- No routing (PRD-08).
- No SQLite (PRD-10).
