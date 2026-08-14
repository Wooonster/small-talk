import { useEffect, useMemo, useRef, useState } from "react";
import { ArrowUp, Keyboard, MessageCircleMore, Mic, RotateCcw, Share2, Sparkles, Square, Volume2, Waves } from "lucide-react";
import { useTranslation } from "react-i18next";
import type { Capabilities } from "@smalltalk/contracts";
import { Link } from "react-router-dom";
import { getCapabilities, replyToPractice, speakText, startPractice } from "../api";
import { cardVariant, localize, practiceOpeningForScene, sceneFor } from "../content";
import { ShareStudio } from "../components/ShareStudio";
import type { StoredPracticeMessage, StoredSession } from "../db";
import { PageTitle } from "../components/PageTitle";
import { useAppState } from "../state";
import { browserSpeechRecognition, U2VoiceRecorder, type BrowserRecognition } from "../voice";

type VoiceStatus = "idle" | "preparing" | "listening" | "transcribing" | "sending" | "speaking";
type InputMode = "text" | "voice";

const message = (role: "assistant" | "user", text: string, feedbackHint?: string): StoredPracticeMessage => ({
  id: crypto.randomUUID(), role, text, feedbackHint, timestamp: new Date().toISOString(),
});

export function PracticePage() {
  const { t } = useTranslation(); const state = useAppState();
  const card = state.activeCard; const variant = cardVariant(card, state.tone); const scene = sceneFor(card.scene)!;
  const [session, setSession] = useState<StoredSession | null>(null);
  const [draft, setDraft] = useState(""); const [loading, setLoading] = useState(false);
  const [inputMode, setInputMode] = useState<InputMode>("voice"); const [voiceStatus, setVoiceStatus] = useState<VoiceStatus>("idle");
  const [voiceError, setVoiceError] = useState(""); const [shareOpen, setShareOpen] = useState(false);
  const [capabilities, setCapabilities] = useState<Capabilities>({ practice: "mock", asr: "browser", tts: "browser" });
  const sessionKey = `${card.id}:${state.tone}:${state.locale}`; const initializedKey = useRef("");
  const recorder = useRef<U2VoiceRecorder | null>(null);
  const browserRecognition = useRef<BrowserRecognition | null>(null);
  const transcriptEnd = useRef<HTMLDivElement>(null);

  useEffect(() => { void getCapabilities().then(setCapabilities).catch(() => undefined); }, []);
  useEffect(() => {
    if (initializedKey.current === sessionKey) return;
    initializedKey.current = sessionKey; void beginSession();
    return () => { void recorder.current?.cancel(); browserRecognition.current?.abort(); };
  }, [sessionKey]);
  useEffect(() => { transcriptEnd.current?.scrollIntoView({ behavior: "smooth", block: "nearest" }); }, [session?.messages.length, loading]);

  async function beginSession(forceNew = false) {
    setLoading(true); setVoiceError("");
    try {
      if (!forceNew) {
        const existing = await state.findResumableSession(card.id, state.tone);
        if (existing) {
          setSession(existing);
          return;
        }
      }
      const response = await startPractice(card.id, state.tone, state.locale);
      const next: StoredSession = { id: crypto.randomUUID(), cardId: card.id, tone: state.tone, messages: [message("assistant", response.reply.text, response.reply.feedbackHint)], feedbackSummary: response.reply.feedbackHint, updatedAt: new Date().toISOString() };
      setSession(next); await state.saveSession(next);
    } catch {
      const feedback = state.locale === "zh-CN" ? "先说一句简短、自然、容易接住的话。" : "Start with one short, natural line that is easy to answer.";
      const next: StoredSession = { id: crypto.randomUUID(), cardId: card.id, tone: state.tone, messages: [message("assistant", practiceOpeningForScene(card.scene), feedback)], feedbackSummary: feedback, updatedAt: new Date().toISOString() };
      setSession(next); await state.saveSession(next);
    } finally { setLoading(false); }
  }

  async function send(text: string, voice = false) {
    const trimmed = text.trim(); if (!trimmed || !session || loading) return;
    const withUser: StoredSession = { ...session, messages: [...session.messages, message("user", trimmed)], updatedAt: new Date().toISOString() };
    setDraft(""); setSession(withUser); setLoading(true); if (voice) setVoiceStatus("sending"); await state.saveSession(withUser);
    try {
      const response = await replyToPractice({ cardId: card.id, tone: state.tone, locale: state.locale, history: withUser.messages.slice(-10).map(({ role, text: body }) => ({ role, text: body })) });
      const next = { ...withUser, messages: [...withUser.messages, message("assistant", response.reply.text, response.reply.feedbackHint)], feedbackSummary: response.reply.feedbackHint, updatedAt: new Date().toISOString() };
      setSession(next); await state.saveSession(next);
      if (voice) { setVoiceStatus("speaking"); await speakText(response.reply.text, state.locale).catch(() => undefined); }
    } catch {
      const fallbackText = mockReply(trimmed, withUser.messages.length);
      const feedback = state.locale === "zh-CN" ? "很好。再加一个轻松的问题，让对方更容易继续。" : "Nice. Add one soft question so the other person has room to continue.";
      const next = { ...withUser, messages: [...withUser.messages, message("assistant", fallbackText, feedback)], feedbackSummary: feedback, updatedAt: new Date().toISOString() };
      setSession(next); await state.saveSession(next);
      if (voice) { setVoiceStatus("speaking"); await speakText(fallbackText, state.locale).catch(() => undefined); }
    } finally { setLoading(false); setVoiceStatus("idle"); }
  }

  async function handleVoice() {
    setVoiceError("");
    if (voiceStatus === "listening") {
      setVoiceStatus("transcribing");
      if (recorder.current) {
        try { const text = await recorder.current.stop(); recorder.current = null; await send(text, true); }
        catch (error) { setVoiceError(error instanceof Error ? error.message : t("practice.unavailable")); setVoiceStatus("idle"); }
      } else browserRecognition.current?.stop();
      return;
    }
    if (voiceStatus !== "idle") return;
    setVoiceStatus("preparing");
    if (capabilities.asr === "u2") {
      try {
        const active = new U2VoiceRecorder(); recorder.current = active;
        await active.start(`${localize(card.title, state.locale)}. ${variant.opener.text}`, state.locale, () => undefined, (error) => { setVoiceError(error.message); setVoiceStatus("idle"); });
        setVoiceStatus("listening"); return;
      } catch { recorder.current = null; }
    }
    const Recognition = browserSpeechRecognition();
    if (!Recognition) { setVoiceError(t("practice.unavailable")); setVoiceStatus("idle"); return; }
    const recognition = new Recognition(); browserRecognition.current = recognition;
    recognition.lang = "en-US"; recognition.interimResults = true; recognition.continuous = false;
    let finalText = "";
    recognition.onresult = (event) => { for (let index = 0; index < event.results.length; index += 1) if (event.results[index]!.isFinal) finalText += event.results[index]![0].transcript; };
    recognition.onerror = () => { setVoiceError(t("practice.micDenied")); setVoiceStatus("idle"); };
    recognition.onend = () => { browserRecognition.current = null; if (finalText.trim()) void send(finalText, true); else setVoiceStatus("idle"); };
    try { recognition.start(); setVoiceStatus("listening"); } catch { setVoiceError(t("practice.micDenied")); setVoiceStatus("idle"); }
  }

  const voiceLabel = { idle: t("practice.speak"), preparing: t("practice.start"), listening: t("practice.listening"), transcribing: t("practice.transcribing"), sending: t("practice.sending"), speaking: t("practice.speaking") }[voiceStatus];
  const latestFeedback = session?.feedbackSummary;
  const voiceBusy = voiceStatus !== "idle" && voiceStatus !== "listening";

  return <div className="page practice-page">
    <div className="practice-title-row"><PageTitle eyebrow={t("practice.eyebrow")} title={t("practice.title")} /><button type="button" className="round-action" onClick={() => setShareOpen(true)} disabled={!session} aria-label={t("practice.shareRecap")}><Share2 /></button></div>
    <section className="practice-room">
      <header className="practice-scene"><div><small>{scene.routeCode} · {localize(scene.title, state.locale)}</small><h2>{localize(card.title, state.locale)}</h2></div><Link to="/" aria-label={t("today.openPractice")}><MessageCircleMore /></Link></header>
      <div className="voice-hero">
        <div className={`voice-orbit status-${voiceStatus}`}><span /><Waves /><i /></div>
        <div><small>{t("practice.voiceChat")}</small><strong>{voiceLabel}</strong><p>{capabilities.asr === "u2" ? "U2 Realtime Voice" : "Browser Voice · English"}</p></div>
        <button type="button" onClick={() => void handleVoice()} disabled={voiceBusy} aria-label={voiceLabel}>{voiceStatus === "listening" ? <Square /> : <Mic />}</button>
      </div>
      {voiceError && <p className="inline-error" role="alert">{voiceError}</p>}
      <div className="practice-grid">
        <aside className="rescue-panel"><div><Sparkles /><h3>{t("practice.quickRescue")}</h3></div>{card.rescuePrompts.map((prompt) => <button type="button" key={prompt.id} onClick={() => { setInputMode("text"); setDraft(prompt.suggestedReply.text); }}><small>{localize(prompt.situation, state.locale)}</small><strong>{prompt.suggestedReply.text}</strong>{state.locale === "zh-CN" && <span>{prompt.suggestedReply.translation}</span>}</button>)}</aside>
        <section className="transcript-panel"><header><span><MessageCircleMore /><h3>{t("practice.transcript")}</h3></span><div className="transcript-actions"><small>{state.locale === "zh-CN" ? `${t("practice.englishDialogue")} · ${t("practice.chineseCoaching")}` : t("practice.englishDialogue")}</small><button type="button" className="text-action" onClick={() => { initializedKey.current = ""; void beginSession(true); }}><RotateCcw />{t("practice.newSession")}</button></div></header>
          <div className="message-list">{session?.messages.map((item) => <article key={item.id} className={`message ${item.role}`}><small>{item.role === "user" ? t("common.me") : t("common.partner")}</small><p>{item.text}</p>{item.role === "assistant" && item.feedbackHint && <em>{item.feedbackHint}</em>}</article>)}{loading && <div className="thinking"><span /><span /><span /> {t("practice.thinking")}</div>}<div ref={transcriptEnd} /></div>
          {latestFeedback && <div className="session-note"><Volume2 /><div><small>{t("practice.note")}</small><p>{latestFeedback}</p></div></div>}
        </section>
      </div>
    </section>
    <div className="practice-dock">
      <div className="mode-toggle"><button type="button" className={inputMode === "voice" ? "is-active" : ""} onClick={() => setInputMode("voice")}><Mic />{t("practice.voiceMode")}</button><button type="button" className={inputMode === "text" ? "is-active" : ""} onClick={() => setInputMode("text")}><Keyboard />{t("practice.textMode")}</button></div>
      {inputMode === "text" ? <form onSubmit={(event) => { event.preventDefault(); void send(draft); }}><label className="sr-only" htmlFor="practice-draft">{t("practice.typePlaceholder")}</label><textarea id="practice-draft" rows={1} value={draft} onChange={(event) => setDraft(event.target.value)} placeholder={t("practice.typePlaceholder")} /><button type="submit" disabled={!draft.trim() || loading} aria-label={t("practice.send")}><ArrowUp /></button></form> : <button className={`voice-dock-button ${voiceStatus === "listening" ? "is-listening" : ""}`} type="button" disabled={voiceBusy} onClick={() => void handleVoice()}>{voiceStatus === "listening" ? <Square /> : <Mic />}<span>{voiceLabel}</span></button>}
      <button type="button" className="new-session" onClick={() => { initializedKey.current = ""; void beginSession(true); }}><RotateCcw />{t("practice.newSession")}</button>
    </div>
    {session && <ShareStudio card={card} session={session} open={shareOpen} onClose={() => setShareOpen(false)} />}
  </div>;
}

function mockReply(input: string, turn: number) {
  const replies = ["That makes sense. What made you notice it today?", "I get that. Is that usually how you feel about it?", "That's interesting—tell me one more thing about it."];
  return input.includes("?") ? replies[turn % replies.length]! : "I can see that. What would make it even better?";
}
