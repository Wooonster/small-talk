# Current product brief

Smalltalk helps people practice low-pressure English small talk. The product is a set of ticket-style conversation cards, a scene catalog, a voice-first practice room, a Trending feed, and a local Saved shelf. There is no account requirement on `main`.

## Scope by branch

| Branch | Ships | Does not ship |
|---|---|---|
| `main` | iOS app, Widget, shared content, guest persistence | Login, Sign in with Apple, Web client |
| `auth-enabled` | Everything on `main`, plus local SQLite auth, Keychain sessions, Saved-tab sign-in | Cloud accounts, Web client |
| `web` | Bilingual Web app, Fastify practice/speech API, PWA shell, IndexedDB | Widget, native speech stack, iOS auth |

Historical story files stay in `archive/`. They are implementation records, not the live backlog:

- `archive/v1-plan/` — original MVP plan
- `archive/2026-04-15-v2-features/` — Trending, Widget, scenes, practice polish
- `archive/2026-04-21-auth-system/` — auth PRDs that apply only to `auth-enabled`

## Current product rules

1. Guest-first. Opening the app never blocks on sign-in.
2. Practice stays English. Translations and coaching may be Chinese on Web; the partner still speaks English.
3. Local persistence is versioned. Practice history is capped (40 sessions, 80 turns) and can be resumed, deleted, or exported.
4. Shared JSON in `shared/content/` is the only card/Trending catalog. Do not fork IDs per platform.
5. Model traffic stays behind provider interfaces (`PracticeProvider`, `PracticeSpeechProvider`, Web `/api/*`). Missing keys fall back to a local partner.

## Active surfaces

- **Today** — daily card, flip, tone variants, share studio
- **Scenes** — 20 rooms, topic grid
- **Practice** — voice/text turns, rescue lines, transcript, new-session control
- **Trending** — tag-filter feed
- **Saved** — bookmarks, recents, practice history with resume / export / delete

## Out of scope on `main`

- User accounts, password reset, SMS, Apple sign-in
- Cloud sync, cross-device restore, iOS ↔ Web import
- Unbounded practice history
