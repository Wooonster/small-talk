# Smalltalk

Smalltalk is a low-pressure English conversation practice product. The ticket-style cards, scenes, and practice loop are shared; the clients live on separate branches.

| Branch | What it contains |
|---|---|
| `main` | iOS app + Widget. Guest-only. No login, no Web client. |
| `auth-enabled` | iOS app with the local auth system (SQLite accounts, Keychain sessions, Sign in with Apple). |
| `web` | React/TypeScript Web client, Fastify practice/speech server, and shared content. |

Shared conversation content lives in `shared/content/` and is the source of truth for cards and Trending topics.

## Auth (`auth-enabled` only)

This branch restores local-first accounts. Guest mode remains the default; sign-in opens from the Saved tab.

- SQLite database: `Application Support/smalltalk_auth.sqlite`, `user_version = 1`
- Sessions live in Keychain, not UserDefaults
- Practice/bookmarks rebind to `Smalltalk.PersistedEnvelope.v2.<userID>` after sign-in
- In DEBUG builds, set `SMALLTALK_USE_MOCK_AUTH=1` to force `MockAuthProvider`
- Development SMS codes print locally; Apple ID tokens are decoded for `sub` without signature verification in v1

## Run iOS (`main` / `auth-enabled`)

1. Open `Smalltalk.xcodeproj` in Xcode.
2. Choose an iPhone simulator and run the `Smalltalk` scheme.

iOS keeps an English interface and persists bookmarks, recents, and practice history in `UserDefaults` (`PersistedEnvelope` schema v2). Stores and the Widget decode `shared/content/cards.json` and `shared/content/trending.json`.

Validate:

```sh
xcodebuild -project Smalltalk.xcodeproj -scheme Smalltalk -sdk iphonesimulator -configuration Debug CODE_SIGNING_ALLOWED=NO build
xcodebuild -project Smalltalk.xcodeproj -scheme Smalltalk -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 17' test
```

## Run Web (`web` branch)

```sh
git checkout web
cd web
corepack enable
pnpm install
pnpm validate:content
pnpm dev
```

See [web/README.md](web/README.md) on that branch for environment variables, language behavior, Docker, and API contracts.

## Persistence

Both clients now version their local stores and cap practice history.

- iOS: `Smalltalk.PersistedEnvelope.v2.guest`, schema version `2`, max 40 sessions / 80 turns.
- Web: Dexie database `smalltalk-web`, schema version `2`, same caps.
- Saved practice can be resumed, deleted, or exported as JSON.
- Legacy v1 envelopes and IndexedDB v1 databases migrate in place. Details: [docs/persistence.md](docs/persistence.md).

## Product docs

- [docs/prd.md](docs/prd.md) — current product brief and branch scope
- [docs/persistence.md](docs/persistence.md) — schema, migration, and storage limits
- [docs/model-integration.md](docs/model-integration.md) — practice / ASR / TTS providers
- Historical PRDs stay under `archive/` (v1 plan, v2 features, auth system)

## Shared content rules

- `shared/content/` is the canonical content source for iOS and Web.
- Keep IDs and array order stable so saved cards and daily selection remain compatible.
- English practice text stays in `text`; Chinese assistance stays in `translation` or `zhCN`.
- Every localizable field must include both languages. The Web build fails when content is incomplete.
- The Web language switch does not add a Chinese role-play mode; partner dialogue and speech remain English.
