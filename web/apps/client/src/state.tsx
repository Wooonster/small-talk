import { createContext, useContext, useEffect, useMemo, useState, type PropsWithChildren } from "react";
import { useLiveQuery } from "dexie-react-hooks";
import type { Locale, Tone, TopicCard } from "@smalltalk/contracts";
import { cards, cardForToday } from "./content";
import {
  db,
  deleteSession,
  ensureSchema,
  findResumableSession,
  getSetting,
  rememberCard,
  saveSession as persistSession,
  setSetting,
  type StoredSession,
} from "./db";
import { setLocale as applyLocale, storedLocale } from "./i18n";

type AppState = {
  locale: Locale;
  tone: Tone;
  activeCard: TopicCard;
  savedCardIds: Set<string>;
  recentCardIds: string[];
  sessions: StoredSession[];
  setLocale(locale: Locale): Promise<void>;
  setTone(tone: Tone): void;
  focusCard(card: TopicCard): void;
  goNext(): void;
  goPrevious(): void;
  toggleSaved(card: TopicCard): Promise<void>;
  saveSession(session: StoredSession): Promise<void>;
  resumeSession(session: StoredSession): void;
  deleteSession(id: string): Promise<void>;
  findResumableSession(cardId: string, tone: Tone): Promise<StoredSession | undefined>;
};

const StateContext = createContext<AppState | null>(null);

export function AppStateProvider({ children }: PropsWithChildren) {
  const [locale, setLocaleState] = useState<Locale>(storedLocale);
  const [tone, setToneState] = useState<Tone>("natural");
  const [activeCardId, setActiveCardId] = useState(cardForToday().id);
  const savedCards = useLiveQuery(() => db.savedCards.orderBy("savedAt").reverse().toArray(), [], []);
  const recentCards = useLiveQuery(() => db.recentCards.orderBy("viewedAt").reverse().toArray(), [], []);
  const sessions = useLiveQuery(() => db.sessions.orderBy("updatedAt").reverse().toArray(), [], []);

  useEffect(() => {
    void ensureSchema();
    void Promise.all([getSetting("tone"), getSetting("activeCardId"), getSetting("locale")]).then(([savedTone, savedCard, savedLocale]) => {
      if (savedTone && ["natural", "humorous", "polite", "breezy"].includes(savedTone)) setToneState(savedTone as Tone);
      if (savedCard && cards.some((card) => card.id === savedCard)) setActiveCardId(savedCard);
      if (savedLocale === "en" || savedLocale === "zh-CN") {
        setLocaleState(savedLocale);
        void applyLocale(savedLocale);
      }
    });
  }, []);

  const activeCard = cards.find((card) => card.id === activeCardId) ?? cardForToday();
  const focusCard = (card: TopicCard) => {
    setActiveCardId(card.id);
    void setSetting("activeCardId", card.id);
    void rememberCard(card.id);
  };
  const activeIndex = Math.max(0, cards.findIndex((card) => card.id === activeCard.id));
  const goNext = () => focusCard(cards[(activeIndex + 1) % cards.length]!);
  const goPrevious = () => focusCard(cards[(activeIndex - 1 + cards.length) % cards.length]!);

  const value = useMemo<AppState>(() => ({
    locale,
    tone,
    activeCard,
    savedCardIds: new Set(savedCards.map((item) => item.cardId)),
    recentCardIds: recentCards.map((item) => item.cardId),
    sessions,
    async setLocale(next) {
      setLocaleState(next);
      await Promise.all([applyLocale(next), setSetting("locale", next)]);
    },
    setTone(next) {
      setToneState(next);
      void setSetting("tone", next);
    },
    focusCard,
    goNext,
    goPrevious,
    async toggleSaved(card) {
      if (savedCards.some((item) => item.cardId === card.id)) await db.savedCards.delete(card.id);
      else await db.savedCards.put({ cardId: card.id, savedAt: new Date().toISOString() });
    },
    async saveSession(session) {
      await persistSession(session);
    },
    resumeSession(session) {
      const card = cards.find((item) => item.id === session.cardId);
      if (!card) return;
      setToneState(session.tone);
      void setSetting("tone", session.tone);
      void setSetting("currentSessionId", session.id);
      focusCard(card);
    },
    async deleteSession(id) {
      await deleteSession(id);
    },
    findResumableSession,
  }), [locale, tone, activeCard, savedCards, recentCards, sessions]);

  return <StateContext.Provider value={value}>{children}</StateContext.Provider>;
}

export function useAppState() {
  const state = useContext(StateContext);
  if (!state) throw new Error("useAppState must be used inside AppStateProvider");
  return state;
}
