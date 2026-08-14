# Local persistence

Smalltalk stores bookmarks, recents, and practice transcripts on device. Schema version `2` is current on both iOS and Web.

## Limits

| Limit | Value |
|---|---|
| Practice sessions | 40, newest `updatedAt` kept |
| Turns per session | 80, oldest turns dropped |
| Recent practice IDs (iOS) | 8 |
| Recent cards | 12 |

## iOS (`UserDefaults`)

Keys:

- Current: `Smalltalk.PersistedEnvelope.v2.guest` (or `v2.<userID>` on `auth-enabled`)
- Legacy: `Smalltalk.PersistedEnvelope.v1`, then `Smalltalk.PersistedEnvelope.v1.guest`

`PersistedEnvelope` JSON:

```json
{
  "schemaVersion": 2,
  "savedState": { "savedCardIDs": [], "recentCardIDs": [], "recentPracticeIDs": [] },
  "practiceSessions": [],
  "dailyCardID": "office-standup",
  "dailyCardDate": "2026-08-14",
  "currentPracticeSessionID": null
}
```

Missing `schemaVersion` decodes as `1`. Missing `updatedAt` on a session becomes `Date.distantPast` so those rows prune first. Migration copies v1 payloads onto the v2 key and trims to the caps above.

Tests: `SmalltalkTests/PersistenceStoreTests.swift`.

## Web (IndexedDB)

Database name: `smalltalk-web` (Dexie).

| Version | Stores |
|---|---|
| 1 | `settings`, `savedCards`, `recentCards`, `sessions` (`&id, cardId, updatedAt`) |
| 2 | same, plus `sessions.tone` and `schemaVersion` in `settings` |

`ensureSchema()` writes `settings.schemaVersion = "2"` and prunes. Opening a v1 database runs the Dexie `version(2)` upgrade.

Tests: `web/apps/client/src/db.test.ts` (on the `web` branch).

## Session operations

- **Resume** — reopen the latest (or explicitly chosen) session for the same card + tone instead of starting a new partner turn.
- **New practice** — mint a fresh session; older ones stay until the cap drops them.
- **Delete** — remove one session from local storage.
- **Export** — pretty-printed JSON (`schemaVersion`, `exportedAt`, `sessions`) via the iOS share sheet or a browser download.

There is no cloud backup. Clearing the app or the browser origin deletes this data.
