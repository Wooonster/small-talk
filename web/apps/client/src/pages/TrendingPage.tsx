import { useMemo, useState } from "react";
import { ChevronDown, ExternalLink } from "lucide-react";
import { AnimatePresence, motion } from "motion/react";
import { useTranslation } from "react-i18next";
import { localize, trendingContent } from "../content";
import { PageTitle } from "../components/PageTitle";
import { useAppState } from "../state";

export function TrendingPage() {
  const { t } = useTranslation(); const { locale } = useAppState();
  const [tag, setTag] = useState<string | null>(null);
  const topics = useMemo(() => trendingContent.topics.filter((topic) => !tag || topic.tags.includes(tag)).slice(0, 20), [tag]);
  return <div className="page list-page"><PageTitle eyebrow={t("trending.eyebrow")} title={t("trending.title")} />
    <div className="chip-row trending-tags"><button className={`chip ${tag === null ? "is-active" : ""}`} onClick={() => setTag(null)}>{t("common.all")}</button>{trendingContent.tags.map((item) => <button key={item.id} className={`chip ${tag === item.id ? "is-active" : ""}`} onClick={() => setTag(tag === item.id ? null : item.id)}>{localize(item.label, locale)}</button>)}</div>
    {topics.length ? <div className="trending-list">{topics.map((topic, index) => <TrendingRow key={topic.id} topic={topic} index={index} />)}</div> : <p className="empty-copy">{t("trending.empty")}</p>}
  </div>;
}

function TrendingRow({ topic, index }: { topic: (typeof trendingContent.topics)[number]; index: number }) {
  const { t } = useTranslation(); const { locale } = useAppState(); const [open, setOpen] = useState(false);
  return <article className={`trending-row ${open ? "is-open" : ""}`}>
    <button type="button" onClick={() => setOpen((value) => !value)} aria-expanded={open}>
      <span className="trend-index">{String(index + 1).padStart(2, "0")}</span><span className="trend-copy"><small>{topic.sourceLabel} · {topic.ageDays === 0 ? t("trending.today") : t("trending.daysAgo", { count: topic.ageDays })}</small><strong>{localize(topic.headline, locale)}</strong><p>{localize(topic.teaser, locale)}</p><span className="mini-tags">{topic.tags.map((tag) => <i key={tag}>{localize(trendingContent.tags.find((item) => item.id === tag)!.label, locale)}</i>)}</span></span><ChevronDown className="trend-chevron" />
    </button>
    <AnimatePresence initial={false}>{open && <motion.div className="trend-opener" initial={{ opacity: 0, y: -8 }} animate={{ opacity: 1, y: 0 }} exit={{ opacity: 0, y: -6 }}><small>{t("trending.opener")}</small><q>{topic.suggestedOpener.text}</q>{locale === "zh-CN" && <p>{topic.suggestedOpener.translation}</p>}<ExternalLink /></motion.div>}</AnimatePresence>
  </article>;
}

