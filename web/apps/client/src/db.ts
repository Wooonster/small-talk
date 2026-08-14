import Dexie, { type EntityTable } from "dexie";
import type { Tone } from "@smalltalk/contracts";

export const SCHEMA_VERSION = 2;
export const STORAGE_LIMITS = {
  maxSessions: 40,
  maxMessagesPerSession: 80,
  maxRecentCards: 12,
} as const;

export type StoredPracticeMessage = {
  id: string;
  role: "assistant" | "user";
  text: string;
  feedbackHint?: string;
  timestamp: string;
};

export type StoredSession = {
  id: string;
  cardId: string;
  tone: Tone;
  messages: StoredPracticeMessage[];
  feedbackSummary?: string;
  updatedAt: string;
};

export type SavedCard = { cardId: string; savedAt: string };
export type RecentCard = { cardId: string; viewedAt: string };
export type Setting = { key: string; value: string };

export type PracticeExportDocument = {
  schemaVersion: number;
  exportedAt: string;
  sessions: StoredSession[];
};

export class SmalltalkDB extends Dexie {
  settings!: EntityTable<Setting, "key">;
  savedCards!: EntityTable<SavedCard, "cardId">;
  recentCards!: EntityTable<RecentCard, "cardId">;
  sessions!: EntityTable<StoredSession, "id">;

  constructor(name = "smalltalk-web") {
    super(name);
    this.version(1).stores({
      settings: "&key",
      savedCards: "&cardId, savedAt",
      recentCards: "&cardId, viewedAt",
      sessions: "&id, cardId, updatedAt",
    });
    this.version(SCHEMA_VERSION)
      .stores({
        settings: "&key",
        savedCards: "&cardId, savedAt",
        recentCards: "&cardId, viewedAt",
        sessions: "&id, cardId, tone, updatedAt",
      })
      .upgrade(async (transaction) => {
        await migrateSessionsTable(transaction.table("sessions"));
        await transaction.table("settings").put({ key: "schemaVersion", value: String(SCHEMA_VERSION) });
      });
  }
}

export const db = new SmalltalkDB();

export async function setSetting(key: string, value: string) {
  await db.settings.put({ key, value });
}

export async function getSetting(key: string) {
  return (await db.settings.get(key))?.value;
}

export async function ensureSchema() {
  const current = await getSetting("schemaVersion");
  if (current !== String(SCHEMA_VERSION)) {
    await setSetting("schemaVersion", String(SCHEMA_VERSION));
  }
  await pruneStorage();
}

export async function saveSession(session: StoredSession) {
  const trimmed: StoredSession = {
    ...session,
    messages: session.messages.slice(-STORAGE_LIMITS.maxMessagesPerSession),
    updatedAt: session.updatedAt || new Date().toISOString(),
  };
  await db.sessions.put(trimmed);
  await setSetting("currentSessionId", trimmed.id);
  await pruneSessions();
}

export async function findResumableSession(cardId: string, tone: Tone) {
  const preferredId = await getSetting("currentSessionId");
  if (preferredId) {
    const preferred = await db.sessions.get(preferredId);
    if (preferred && preferred.cardId === cardId && preferred.tone === tone && preferred.messages.length > 0) {
      return preferred;
    }
  }
  const matches = await db.sessions.where("cardId").equals(cardId).toArray();
  return matches
    .filter((session) => session.tone === tone && session.messages.length > 0)
    .sort((left, right) => right.updatedAt.localeCompare(left.updatedAt))[0];
}

export async function deleteSession(id: string) {
  await db.sessions.delete(id);
  const current = await getSetting("currentSessionId");
  if (current === id) await setSetting("currentSessionId", "");
}

export async function rememberCard(cardId: string) {
  await db.recentCards.put({ cardId, viewedAt: new Date().toISOString() });
  const extras = await db.recentCards.orderBy("viewedAt").reverse().offset(STORAGE_LIMITS.maxRecentCards).primaryKeys();
  if (extras.length) await db.recentCards.bulkDelete(extras);
}

export async function pruneStorage() {
  await pruneSessions();
  const extraCards = await db.recentCards.orderBy("viewedAt").reverse().offset(STORAGE_LIMITS.maxRecentCards).primaryKeys();
  if (extraCards.length) await db.recentCards.bulkDelete(extraCards);
}

export async function pruneSessions() {
  const extras = await db.sessions.orderBy("updatedAt").reverse().offset(STORAGE_LIMITS.maxSessions).primaryKeys();
  if (extras.length) await db.sessions.bulkDelete(extras);
  const sessions = await db.sessions.toArray();
  for (const session of sessions) {
    if (session.messages.length > STORAGE_LIMITS.maxMessagesPerSession) {
      await db.sessions.put({
        ...session,
        messages: session.messages.slice(-STORAGE_LIMITS.maxMessagesPerSession),
      });
    }
  }
}

export async function exportSessions(sessions?: StoredSession[]): Promise<PracticeExportDocument> {
  const payload = sessions ?? (await db.sessions.orderBy("updatedAt").reverse().toArray());
  return {
    schemaVersion: SCHEMA_VERSION,
    exportedAt: new Date().toISOString(),
    sessions: payload.map((session) => ({
      ...session,
      messages: session.messages.slice(-STORAGE_LIMITS.maxMessagesPerSession),
    })),
  };
}

export function downloadExport(payload: PracticeExportDocument, filename?: string) {
  const blob = new Blob([JSON.stringify(payload, null, 2)], { type: "application/json" });
  const url = URL.createObjectURL(blob);
  const link = window.document.createElement("a");
  link.href = url;
  link.download = filename ?? `smalltalk-practice-${payload.exportedAt.replaceAll(":", "-")}.json`;
  link.click();
  URL.revokeObjectURL(url);
}

async function migrateSessionsTable(table: { toArray(): Promise<StoredSession[]>; put(session: StoredSession): Promise<unknown> }) {
  const sessions = await table.toArray();
  for (const session of sessions) {
    const next: StoredSession = {
      ...session,
      tone: session.tone ?? "natural",
      updatedAt: session.updatedAt || new Date(0).toISOString(),
      messages: (session.messages ?? []).slice(-STORAGE_LIMITS.maxMessagesPerSession),
    };
    await table.put(next);
  }
}
