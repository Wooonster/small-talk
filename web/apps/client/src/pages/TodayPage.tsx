import { useEffect, useState } from "react";
import { Bookmark, ChevronLeft, ChevronRight, MessageCircleMore, RefreshCcw, Share2 } from "lucide-react";
import { motion, useReducedMotion } from "motion/react";
import { useNavigate } from "react-router-dom";
import { useTranslation } from "react-i18next";
import type { Tone } from "@smalltalk/contracts";
import { cards } from "../content";
import { CardPager, TicketCard, ToneRail } from "../components/TicketCard";
import { ShareStudio } from "../components/ShareStudio";
import { PageTitle } from "../components/PageTitle";
import { useAppState } from "../state";

export function TodayPage() {
  const { t } = useTranslation();
  const navigate = useNavigate();
  const reduceMotion = useReducedMotion();
  const state = useAppState();
  const [flipped, setFlipped] = useState(false);
  const [shareOpen, setShareOpen] = useState(false);
  const index = cards.findIndex((card) => card.id === state.activeCard.id);

  const changeCard = (direction: "next" | "previous") => {
    setFlipped(false);
    direction === "next" ? state.goNext() : state.goPrevious();
  };

  useEffect(() => {
    const onKey = (event: KeyboardEvent) => {
      if (event.target instanceof HTMLInputElement || event.target instanceof HTMLTextAreaElement) return;
      if (event.key === "ArrowRight") changeCard("next");
      if (event.key === "ArrowLeft") changeCard("previous");
    };
    addEventListener("keydown", onKey); return () => removeEventListener("keydown", onKey);
  }, [state.activeCard.id]);

  const cycleTone = () => {
    const order: Tone[] = ["natural", "humorous", "polite", "breezy"];
    state.setTone(order[(order.indexOf(state.tone) + 1) % order.length]!);
    setFlipped(false);
  };

  return <div className="page today-page">
    <div className="today-heading"><PageTitle eyebrow={`${t("today.eyebrow")} · ${new Intl.DateTimeFormat(state.locale, { month: "short", day: "numeric" }).format(new Date())}`} title={t("today.title")} /><button type="button" className="round-action share-top" onClick={() => setShareOpen(true)} aria-label={t("today.shareCard")}><Share2 /></button></div>
    <motion.div className="ticket-stage" initial={reduceMotion ? { opacity: 0 } : { opacity: 0, y: 28, scale: .96 }} animate={{ opacity: 1, y: 0, scale: 1 }} transition={{ duration: reduceMotion ? .15 : .62, ease: [.16, 1, .3, 1] }}>
      <button type="button" className="card-arrow previous" onClick={() => changeCard("previous")} aria-label={t("common.previous")}><ChevronLeft /></button>
      <motion.div className="ticket-drag" drag={flipped ? false : "x"} dragConstraints={{ left: 0, right: 0 }} dragElastic={.18} onDragEnd={(_, info) => { if (Math.abs(info.offset.x) > 90) changeCard(info.offset.x < 0 ? "next" : "previous"); }}>
        <TicketCard card={state.activeCard} tone={state.tone} flipped={flipped} onFlip={() => setFlipped((value) => !value)} />
      </motion.div>
      <button type="button" className="card-arrow next" onClick={() => changeCard("next")} aria-label={t("common.next")}><ChevronRight /></button>
    </motion.div>
    <CardPager current={index} total={cards.length} onSelect={(next) => { state.focusCard(cards[next]!); setFlipped(false); }} />
    <ToneRail tone={state.tone} onChange={(tone) => { state.setTone(tone); setFlipped(false); }} />
    <div className="today-actions">
      <button className={state.savedCardIds.has(state.activeCard.id) ? "is-active" : ""} type="button" onClick={() => void state.toggleSaved(state.activeCard)}><Bookmark />{state.savedCardIds.has(state.activeCard.id) ? t("common.saved") : t("common.save")}</button>
      <button type="button" onClick={cycleTone}><RefreshCcw />{t("today.changeTone")}</button>
      <button type="button" onClick={() => navigate("/practice")}><MessageCircleMore />{t("nav.practice")}</button>
    </div>
    <ShareStudio card={state.activeCard} open={shareOpen} onClose={() => setShareOpen(false)} />
  </div>;
}
