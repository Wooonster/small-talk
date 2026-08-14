import { ArrowDown, Languages, RotateCcw, Route, Sparkles } from "lucide-react";
import { useTranslation } from "react-i18next";
import type { Tone, TopicCard } from "@smalltalk/contracts";
import { cardVariant, localize, sceneFor } from "../content";
import { useAppState } from "../state";

export function TicketCard({ card, tone, flipped, onFlip }: { card: TopicCard; tone: Tone; flipped: boolean; onFlip(): void }) {
  const { t } = useTranslation();
  const { locale } = useAppState();
  const variant = cardVariant(card, tone);
  const scene = sceneFor(card.scene)!;
  return (
    <button type="button" className={`ticket-card ${flipped ? "is-flipped" : ""}`} onClick={onFlip} aria-label={flipped ? t("today.flipBack") : t("today.flip")}>
      <span className="ticket-hanger" aria-hidden="true"><i /><i /></span>
      <span className="ticket-card-inner">
        <span className="ticket-face ticket-front">
          <span className="ticket-topline"><span><Route /> {localize(scene.title, locale)}</span><span>{scene.routeCode}</span></span>
          <span className="ticket-heading"><strong>{localize(card.title, locale)}</strong><small>{localize(card.hookLine, locale)}</small></span>
          <span className="ticket-opener"><em>{t("today.suggested")}</em><q>{variant.opener.text}</q>{locale === "zh-CN" && <small>{variant.opener.translation}</small>}</span>
          <span className="ticket-rescue"><Sparkles /><span><em>{t("today.stuck")}</em><strong>{card.rescuePrompts[0]!.suggestedReply.text}</strong>{locale === "zh-CN" && <small>{card.rescuePrompts[0]!.suggestedReply.translation}</small>}</span></span>
          <span className="ticket-flip-hint"><RotateCcw /> {t("today.flip")}</span>
          <span className="ticket-serial">SMALLTALK · {scene.routeCode} · {tone.toUpperCase()}</span>
        </span>
        <span className="ticket-face ticket-back">
          <span className="ticket-topline"><span><Languages /> {t("today.sample")}</span><span>ZH / EN</span></span>
          <span className="dialogue-list">
            {card.dialogues.map((turn, index) => <span className={`dialogue-row ${turn.speaker}`} key={`${turn.speaker}-${index}`}>
              <em>{turn.speaker === "you" ? t("common.me") : t("common.partner")}</em>
              <strong>{turn.text}</strong>
              {locale === "zh-CN" && <small>{turn.translation}</small>}
              <i>{localize(turn.intentLabel, locale)}</i>
            </span>)}
          </span>
          <span className="ticket-followup"><ArrowDown /><span><em>{t("today.followUp")}</em><strong>{variant.followUp.text}</strong>{locale === "zh-CN" && <small>{variant.followUp.translation}</small>}</span></span>
          <span className="ticket-flip-hint"><RotateCcw /> {t("today.flipBack")}</span>
        </span>
      </span>
    </button>
  );
}

export function ToneRail({ tone, onChange }: { tone: Tone; onChange(tone: Tone): void }) {
  const { locale } = useAppState();
  const { t } = useTranslation();
  const labels: Record<Tone, [string, string]> = { natural: ["Natural", "自然"], humorous: ["Humorous", "幽默"], polite: ["Polite", "礼貌"], breezy: ["Breezy", "轻松"] };
  return <section className="tone-section" aria-label={t("today.tone")}><p>{t("today.tone")}</p><div className="chip-row" role="radiogroup">{Object.entries(labels).map(([id, label]) => <button key={id} type="button" role="radio" aria-checked={tone === id} className={`chip ${tone === id ? "is-active" : ""}`} onClick={() => onChange(id as Tone)}>{label[locale === "zh-CN" ? 1 : 0]}</button>)}</div></section>;
}

export function CardPager({ current, total, onSelect }: { current: number; total: number; onSelect(index: number): void }) {
  const { t } = useTranslation();
  return <div className="card-pager"><span>{t("today.cardCount", { current: current + 1, total })}</span><input aria-label={t("today.cardNav")} type="range" min={0} max={Math.max(0, total - 1)} value={current} onChange={(event) => onSelect(Number(event.target.value))} /></div>;
}

