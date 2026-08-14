import { useEffect, useRef, useState } from "react";
import { Check, Copy, Download, Share2, X } from "lucide-react";
import { toPng } from "html-to-image";
import { useTranslation } from "react-i18next";
import type { Tone, TopicCard } from "@smalltalk/contracts";
import { cardVariant, localize, sceneFor } from "../content";
import type { StoredSession } from "../db";
import { useAppState } from "../state";

type Template = "ticket" | "quiet" | "bold";
type Aspect = "feed" | "story";
type ContentType = "card" | "recap";

export function ShareStudio({ card, session, open, onClose }: { card: TopicCard; session?: StoredSession; open: boolean; onClose(): void }) {
  const { t } = useTranslation();
  const { locale, tone } = useAppState();
  const dialog = useRef<HTMLDialogElement>(null);
  const poster = useRef<HTMLDivElement>(null);
  const [template, setTemplate] = useState<Template>("ticket");
  const [aspect, setAspect] = useState<Aspect>("feed");
  const [contentType, setContentType] = useState<ContentType>(session ? "recap" : "card");
  const [showTranslation, setShowTranslation] = useState(locale === "zh-CN");
  const [showFollowUp, setShowFollowUp] = useState(true);
  const [showRescue, setShowRescue] = useState(true);
  const [status, setStatus] = useState("");

  useEffect(() => {
    if (open && !dialog.current?.open) dialog.current?.showModal();
    if (!open && dialog.current?.open) dialog.current.close();
  }, [open]);
  useEffect(() => setShowTranslation(locale === "zh-CN"), [locale]);

  const variant = cardVariant(card, tone);
  const scene = sceneFor(card.scene)!;
  const text = contentType === "recap" && session
    ? `Smalltalk practice recap\n${localize(card.title, locale)}\n${t("shareStudio.sessionNote")}: ${session.feedbackSummary ?? "A steady, low-pressure practice run."}\n${t("shareStudio.nextLine")}: ${variant.followUp.text}`
    : `Smalltalk: ${localize(card.title, locale)}\n${variant.opener.text}${showTranslation ? `\n${variant.opener.translation}` : ""}${showFollowUp ? `\n${t("shareStudio.nextLine")}: ${variant.followUp.text}` : ""}`;

  async function renderPoster() {
    if (!poster.current) throw new Error("Poster unavailable");
    await document.fonts.ready;
    await new Promise<void>((resolve) => requestAnimationFrame(() => requestAnimationFrame(() => resolve())));
    const story = aspect === "story";
    return toPng(poster.current, {
      width: story ? 360 : 480,
      height: story ? 640 : 600,
      pixelRatio: story ? 3 : 2.25,
      backgroundColor: template === "bold" ? "#1c8178" : "#fbf6e9",
      style: { transform: "none", margin: "0" },
    });
  }
  async function download() {
    const data = await renderPoster();
    const link = document.createElement("a"); link.download = `smalltalk-${card.id}-${aspect}.png`; link.href = data; link.click();
    setStatus(t("shareStudio.downloaded"));
  }
  async function share() {
    const data = await renderPoster();
    const blob = await (await fetch(data)).blob();
    const file = new File([blob], `smalltalk-${card.id}.png`, { type: "image/png" });
    if (navigator.share && navigator.canShare?.({ files: [file] })) await navigator.share({ title: "Smalltalk", text, files: [file] });
    else { await download(); setStatus(t("shareStudio.shareUnavailable")); }
  }
  async function copy() { await navigator.clipboard.writeText(text); setStatus(t("shareStudio.copied")); }

  return <dialog ref={dialog} className="share-dialog" onClose={onClose} onCancel={onClose}>
    <div className="share-shell">
      <header className="share-header"><div><p className="eyebrow">SMALLTALK</p><h2>{t("shareStudio.title")}</h2><p>{t("shareStudio.subtitle")}</p></div><button className="icon-button" type="button" onClick={onClose} aria-label={t("common.close")}><X /></button></header>
      <div className="share-workspace">
        <div className="poster-stage">
          <div ref={poster} className={`share-poster template-${template} aspect-${aspect}`}>
            <div className="poster-cutout left" /><div className="poster-cutout right" />
            <div className="poster-brand"><span>SMALLTALK</span><span>{scene.routeCode}</span></div>
            {contentType === "card" ? <>
              <div className="poster-title"><small>{localize(scene.title, locale)} · {tone.toUpperCase()}</small><h3>{localize(card.title, locale)}</h3><p>{localize(card.hookLine, locale)}</p></div>
              <div className="poster-opener"><small>{t("shareStudio.opener")}</small><q>{variant.opener.text}</q>{showTranslation && <p>{variant.opener.translation}</p>}</div>
              {showFollowUp && <div className="poster-detail"><small>{t("shareStudio.nextLine")}</small><strong>{variant.followUp.text}</strong>{showTranslation && <p>{variant.followUp.translation}</p>}</div>}
              {showRescue && <div className="poster-detail"><small>{t("shareStudio.rescue")}</small><strong>{card.rescuePrompts[0]!.suggestedReply.text}</strong></div>}
            </> : <>
              <div className="poster-title"><small>{t("shareStudio.recapLabel")}</small><h3>{localize(card.title, locale)}</h3><p>{localize(scene.title, locale)} · {session?.messages.length ?? 0} {t("common.turns")}</p></div>
              <div className="poster-opener"><small>{t("shareStudio.sessionNote")}</small><q>{session?.feedbackSummary ?? t("savedPage.sessionNote")}</q></div>
              <div className="poster-detail"><small>{t("shareStudio.nextLine")}</small><strong>{variant.followUp.text}</strong>{showTranslation && <p>{variant.followUp.translation}</p>}</div>
              {session && <div className="poster-dialogue">{session.messages.slice(-3).map((message) => <p key={message.id}><small>{message.role === "user" ? t("common.me") : t("common.partner")}</small>{message.text}</p>)}</div>}
            </>}
            <div className="poster-footer"><span>Conversation, less pressure.</span><span>smalltalk</span></div>
          </div>
        </div>
        <aside className="share-controls">
          {session && <Control label={t("shareStudio.content")} values={[["card", t("shareStudio.card")], ["recap", t("shareStudio.recap")]]} value={contentType} onChange={(value) => setContentType(value as ContentType)} />}
          <Control label={t("shareStudio.template")} values={[["ticket", t("shareStudio.ticket")], ["quiet", t("shareStudio.quiet")], ["bold", t("shareStudio.bold")]]} value={template} onChange={(value) => setTemplate(value as Template)} />
          <Control label={t("shareStudio.aspect")} values={[["feed", t("shareStudio.feed")], ["story", t("shareStudio.story")]]} value={aspect} onChange={(value) => setAspect(value as Aspect)} />
          <div className="toggle-list">
            <Toggle label={t("shareStudio.translation")} checked={showTranslation} onChange={setShowTranslation} />
            <Toggle label={t("shareStudio.followUp")} checked={showFollowUp} onChange={setShowFollowUp} />
            <Toggle label={t("shareStudio.rescue")} checked={showRescue} onChange={setShowRescue} />
          </div>
        </aside>
      </div>
      <footer className="share-actions">
        <button className="button primary" type="button" onClick={() => void share()}><Share2 />{t("common.share")}</button>
        <button className="button secondary" type="button" onClick={() => void download()}><Download />{t("common.download")}</button>
        <button className="button ghost" type="button" onClick={() => void copy()}><Copy />{t("common.copy")}</button>
        {status && <span className="share-status" role="status"><Check />{status}</span>}
      </footer>
    </div>
  </dialog>;
}

function Control({ label, values, value, onChange }: { label: string; values: [string, string][]; value: string; onChange(value: string): void }) {
  return <fieldset className="control-group"><legend>{label}</legend><div>{values.map(([id, text]) => <button type="button" key={id} className={id === value ? "is-active" : ""} aria-pressed={id === value} onClick={() => onChange(id)}>{text}</button>)}</div></fieldset>;
}

function Toggle({ label, checked, onChange }: { label: string; checked: boolean; onChange(value: boolean): void }) {
  return <label className="toggle"><span>{label}</span><input type="checkbox" checked={checked} onChange={(event) => onChange(event.target.checked)} /><i aria-hidden="true" /></label>;
}
