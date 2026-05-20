# PRD-10: LocalSQLiteAuthProvider (Real v1 Implementation)

## Introduction

Replace the mock as the production default with an on-device SQLite-backed `AuthProvider`. Accounts, password hashes, Apple-subject mappings, and phone challenges persist in `Application Support/smalltalk_auth.sqlite`. Sessions stay in Keychain. SMS delivery is stubbed by a dev sender that prints / writes to a local log — the real SMS provider is a later PRD. No network.

## Goals

- RELEASE builds authenticate through SQLite — sign-up, sign-in, Apple, phone+code all persist locally.
- Zero SPM dependencies — use Apple's built-in `libsqlite3` directly.
- Schema is versioned so future changes migrate cleanly.
- A single factory decides mock vs SQLite per build config / env.

## User Stories

### US-10-01: Thin SQLite wrapper
**Description:** As a developer, I want a minimal Swift layer over libsqlite3 so every DB call doesn't repeat boilerplate.

**Acceptance Criteria:**
- [ ] New file `Smalltalk/Auth/DB/SQLite.swift`.
- [ ] `final class SQLite`:
  - `init(url: URL) throws` — opens with `SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX`.
  - `func exec(_ sql: String) throws`
  - `func prepare(_ sql: String) throws -> Statement`
  - `func transaction<T>(_ block: () throws -> T) rethrows -> T` (BEGIN / COMMIT / ROLLBACK).
  - `var userVersion: Int32 { get set }` (PRAGMA user_version).
- [ ] `final class Statement` with `bind(_ value: Bindable, at: Int32) throws`, `step() throws -> Bool` (true if row, false if done), typed readers `string(_:)`, `int(_:)`, `double(_:)`, `data(_:)`, `finalize()`.
- [ ] `enum SQLiteError: Error` with code + message.
- [ ] Typecheck passes.

### US-10-02: Schema + migrations
**Description:** As a developer, I want tables created automatically with a versioned schema.

**Acceptance Criteria:**
- [ ] New file `Smalltalk/Auth/DB/AuthSchema.swift`.
- [ ] `enum AuthSchema` with `static func migrate(_ db: SQLite) throws`.
- [ ] Starts at `user_version == 0`. Migration to `1` creates:
  ```sql
  CREATE TABLE users (
    id TEXT PRIMARY KEY NOT NULL,
    username TEXT UNIQUE,
    phone TEXT UNIQUE,
    apple_sub TEXT UNIQUE,
    display_name TEXT,
    pw_hash BLOB,
    pw_salt BLOB,
    created_at REAL NOT NULL
  );
  CREATE TABLE phone_challenges (
    id TEXT PRIMARY KEY NOT NULL,
    phone TEXT NOT NULL,
    code_hash BLOB NOT NULL,
    expires_at REAL NOT NULL,
    attempts INTEGER NOT NULL DEFAULT 0
  );
  CREATE INDEX idx_phone_challenges_phone ON phone_challenges(phone);
  ```
- [ ] Sets `user_version = 1` at the end.
- [ ] Idempotent — running twice does nothing.
- [ ] Typecheck passes.

### US-10-03: Crypto helpers
**Description:** As a developer, I want password hashing and random generation in one place.

**Acceptance Criteria:**
- [ ] New file `Smalltalk/Auth/Crypto.swift`.
- [ ] `enum Crypto`:
  - `static func randomBytes(_ count: Int) -> Data` (via `SecRandomCopyBytes`).
  - `static func pbkdf2(password: String, salt: Data, iterations: Int = 100_000, keyLength: Int = 32) throws -> Data` (CommonCrypto `CCKeyDerivationPBKDF`, SHA-256).
  - `static func constantTimeEquals(_ a: Data, _ b: Data) -> Bool`.
  - `static func sha256(_ data: Data) -> Data` (CryptoKit).
- [ ] Typecheck passes.

### US-10-04: Dev SMS sender
**Description:** As a developer, I want phone+SMS flows testable end-to-end without a real SMS provider.

**Acceptance Criteria:**
- [ ] New file `Smalltalk/Auth/DevSMSCodeSender.swift`.
- [ ] `protocol SMSCodeSender { func send(code: String, to phone: String) async throws }`.
- [ ] `struct DevSMSCodeSender: SMSCodeSender`:
  - Prints `"[DevSMS] \(phone): \(code)"` via `print` and `os_log`.
  - Writes the latest code to `Application Support/smalltalk_sms_log.txt` (overwrite, single line).
- [ ] Typecheck passes.

### US-10-05: LocalSQLiteAuthProvider
**Description:** As a developer, I want the real provider implementing every protocol method against SQLite.

**Acceptance Criteria:**
- [ ] New file `Smalltalk/Auth/LocalSQLiteAuthProvider.swift`.
- [ ] `final class LocalSQLiteAuthProvider: AuthProvider`:
  - `init(dbURL: URL, smsSender: SMSCodeSender = DevSMSCodeSender()) throws` — opens `SQLite`, runs `AuthSchema.migrate`.
  - `signUp(username:password:displayName:)` — inserts user with `Crypto.pbkdf2` hashed password, mints session token, returns `(account, session)`. Throws `.usernameTaken` on UNIQUE violation.
  - `signIn(username:password:)` — fetches user row, re-derives hash with stored salt, `Crypto.constantTimeEquals`. Throws `.invalidCredentials` on mismatch or missing user.
  - `signInWithApple(idToken:nonce:displayName:)` — decodes the `sub` claim from the JWT payload (base64-decode, JSON parse — no signature verification in v1, noted as a limitation). Looks up `apple_sub`, creates row if absent.
  - `startPhoneChallenge(phone:)` — generates a 6-digit code, stores `sha256(code)` with `expires_at = now + 5 min`, purges expired rows for this phone first, calls `smsSender.send`. Returns the `PhoneChallenge`.
  - `verifyPhoneCode(challengeID:code:displayName:)` — looks up challenge, checks not expired, checks `attempts < 5`, constant-time-compares `sha256(code)`. On success: deletes the challenge, upserts the user by phone, mints session. On mismatch: increments `attempts`, throws `.codeIncorrect`.
  - `refresh(_:)` — mints a new token with `expiresAt = now + 30 days`; no row change.
  - `signOut(_:)` — no-op (session deletion is done by `AuthStore` via Keychain).
  - `currentSession()` — returns `nil` (session comes from Keychain, not SQLite).
- [ ] All DB access happens on a serial dispatch queue or inside an actor — no concurrent writers.
- [ ] Token minting uses `Crypto.randomBytes(32).base64EncodedString()`.
- [ ] Typecheck passes.

### US-10-06: AuthProviderFactory
**Description:** As a developer, I want one place that picks the provider at app launch.

**Acceptance Criteria:**
- [ ] New file `Smalltalk/Auth/AuthProviderFactory.swift`.
- [ ] `enum AuthProviderFactory { static func make() -> AuthProvider }`.
- [ ] RELEASE: always returns `LocalSQLiteAuthProvider(dbURL: defaultURL)`.
- [ ] DEBUG: returns `MockAuthProvider()` iff `ProcessInfo.processInfo.environment["SMALLTALK_USE_MOCK_AUTH"] == "1"`, else `LocalSQLiteAuthProvider`.
- [ ] `defaultURL` resolves to `FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first! + "smalltalk_auth.sqlite"`, creating the directory if missing.
- [ ] If `LocalSQLiteAuthProvider` throws during init, log the error and fall back to `MockAuthProvider()` so the app never crashes at launch.
- [ ] `SmalltalkApp` is updated to call the factory (replaces any direct `MockAuthProvider()` instantiation from PRD-08).
- [ ] Typecheck passes.

### US-10-07: README updates
**Description:** As a developer, I want documentation of the storage layer so the next maintainer knows where data lives.

**Acceptance Criteria:**
- [ ] `README.md` gains an "Auth storage" section documenting:
  - DB path (`Application Support/smalltalk_auth.sqlite`)
  - Schema (users / phone_challenges) and current `user_version`
  - How to force mock auth in DEBUG (`SMALLTALK_USE_MOCK_AUTH=1`)
  - The dev SMS log location (`smalltalk_sms_log.txt`)
  - Limitation: Apple ID token is decoded without signature verification in v1.

## Functional Requirements

- FR-1: No ticking-clock race — all `now` comparisons use `Date().timeIntervalSince1970`.
- FR-2: Every `INSERT`/`DELETE` run inside `SQLite.transaction`.
- FR-3: Phone challenge table is pruned of expired rows on every `startPhoneChallenge` call.
- FR-4: Password hashes / salts / code hashes are never logged.

## Non-Goals

- Apple identity-token signature verification (deferred to remote-provider PRD).
- Real SMS delivery.
- Remote backend or sync.
- Account deletion, password reset email flow, MFA.

## Technical Considerations

- Schema v2 bumps will be separate PRDs; each adds a new `if version < N { … ; setVersion = N }` branch inside `AuthSchema.migrate`.
- Sign in with Apple signature verification requires fetching Apple's JWKs — out of scope here because v1 never leaves the device. A follow-up PRD can add a compile-time flag to enable verification when the remote provider ships.
