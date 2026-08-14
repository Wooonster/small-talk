import { afterEach, beforeEach, describe, expect, it } from "vitest";
import "fake-indexeddb/auto";
import Dexie from "dexie";
import {
  SCHEMA_VERSION,
  STORAGE_LIMITS,
  db,
  deleteSession,
  ensureSchema,
  exportSessions,
  findResumableSession,
  getSetting,
  pruneSessions,
  saveSession,
  type StoredSession,
} from "./db";

function session(partial: Partial<StoredSession> & Pick<StoredSession, "id">): StoredSession {
  return {
    cardId: "office-standup",
    tone: "natural",
    messages: [{ id: "m1", role: "assistant", text: "How is the morning going?", timestamp: "2026-01-01T00:00:00.000Z" }],
    updatedAt: "2026-01-01T00:00:00.000Z",
    ...partial,
  };
}

async function resetDatabase() {
  db.close();
  await Dexie.delete("smalltalk-web");
  await db.open();
}

describe("IndexedDB schema and session storage", () => {
  beforeEach(async () => {
    await resetDatabase();
  });

  afterEach(async () => {
    db.close();
    await Dexie.delete("smalltalk-web");
  });

  it("writes the current schema version on ensureSchema", async () => {
    await ensureSchema();
    expect(await getSetting("schemaVersion")).toBe(String(SCHEMA_VERSION));
  });

  it("resumes the preferred session for a card and tone", async () => {
    const older = session({ id: "old", updatedAt: "2026-01-01T00:00:00.000Z" });
    const newer = session({ id: "new", updatedAt: "2026-02-01T00:00:00.000Z" });
    await saveSession(older);
    await saveSession(newer);
    await saveSession(older);

    const resumed = await findResumableSession("office-standup", "natural");
    expect(resumed?.id).toBe("old");
  });

  it("deletes a session and clears the current pointer", async () => {
    await saveSession(session({ id: "keep" }));
    await saveSession(session({ id: "drop", cardId: "cafe-window" }));
    await deleteSession("drop");

    expect(await db.sessions.get("drop")).toBeUndefined();
    expect(await db.sessions.get("keep")).toBeTruthy();
    expect(await getSetting("currentSessionId")).toBe("");
  });

  it("caps stored sessions and trims long transcripts", async () => {
    for (let index = 0; index < STORAGE_LIMITS.maxSessions + 8; index += 1) {
      await saveSession(session({
        id: `s-${index}`,
        updatedAt: new Date(Date.UTC(2026, 0, 1, 0, index)).toISOString(),
        messages: Array.from({ length: STORAGE_LIMITS.maxMessagesPerSession + 12 }, (_, turn) => ({
          id: `m-${index}-${turn}`,
          role: turn % 2 === 0 ? "assistant" : "user",
          text: `line ${turn}`,
          timestamp: new Date(Date.UTC(2026, 0, 1, 0, index, turn)).toISOString(),
        })),
      }));
    }

    await pruneSessions();
    const stored = await db.sessions.toArray();
    expect(stored).toHaveLength(STORAGE_LIMITS.maxSessions);
    expect(stored.every((item) => item.messages.length <= STORAGE_LIMITS.maxMessagesPerSession)).toBe(true);
    expect(stored.some((item) => item.id === `s-${STORAGE_LIMITS.maxSessions + 7}`)).toBe(true);
    expect(stored.some((item) => item.id === "s-0")).toBe(false);
  });

  it("exports JSON with the current schema version", async () => {
    await saveSession(session({ id: "export-me" }));
    const document = await exportSessions();
    expect(document.schemaVersion).toBe(SCHEMA_VERSION);
    expect(document.sessions).toHaveLength(1);
    expect(document.exportedAt).toContain("T");
  });

  it("upgrades a v1 database to schema 2", async () => {
    db.close();
    await Dexie.delete("smalltalk-web");

    const legacy = new Dexie("smalltalk-web");
    legacy.version(1).stores({
      settings: "&key",
      savedCards: "&cardId, savedAt",
      recentCards: "&cardId, viewedAt",
      sessions: "&id, cardId, updatedAt",
    });
    await legacy.open();
    await legacy.table("sessions").put({
      id: "legacy-1",
      cardId: "office-standup",
      tone: "breezy",
      messages: [{ id: "m1", role: "user", text: "hey", timestamp: "2026-01-01T00:00:00.000Z" }],
      updatedAt: "2026-01-02T00:00:00.000Z",
    });
    legacy.close();

    await db.open();
    expect(db.verno).toBe(SCHEMA_VERSION);
    const migrated = await db.sessions.get("legacy-1");
    expect(migrated?.tone).toBe("breezy");
  });
});
