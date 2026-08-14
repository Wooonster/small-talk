import { ArrowLeft, Badge, BookOpen, Briefcase, Coffee, ContactRound, Dumbbell, Gamepad2, Heart, House, Leaf, MessagesSquare, Music2, PartyPopper, PawPrint, Plane, ShoppingBag, Sun, TrainFront, Trophy, Users } from "lucide-react";
import { motion } from "motion/react";
import { Link, useNavigate, useParams } from "react-router-dom";
import { useTranslation } from "react-i18next";
import type { ComponentType } from "react";
import { localize, sceneCards, sceneFor, scenes } from "../content";
import { PageTitle } from "../components/PageTitle";
import { useAppState } from "../state";

const icons: Record<string, ComponentType> = { briefcase: Briefcase, coffee: Coffee, "party-popper": PartyPopper, users: Users, heart: Heart, plane: Plane, "train-front": TrainFront, dumbbell: Dumbbell, house: House, "contact-round": ContactRound, "book-open": BookOpen, badge: Badge, "messages-square": MessagesSquare, "gamepad-2": Gamepad2, "shopping-bag": ShoppingBag, leaf: Leaf, trophy: Trophy, "music-2": Music2, "paw-print": PawPrint, sun: Sun };

export function ScenesPage() {
  const { t } = useTranslation();
  const { locale } = useAppState();
  return <div className="page wide-page"><PageTitle eyebrow={t("scenes.eyebrow")} title={t("scenes.title")} />
    <div className="scene-grid">{scenes.map((scene, index) => {
      const Icon = icons[scene.icon] ?? Coffee;
      return <motion.div key={scene.id} initial={{ opacity: 0, y: 14 }} animate={{ opacity: 1, y: 0 }} transition={{ delay: Math.min(index, 8) * .035 }}>
        <Link className="scene-tile" to={`/scenes/${scene.id}`} aria-label={t("scenes.open", { scene: localize(scene.title, locale) })}>
          <span className="scene-number">{String(index + 1).padStart(2, "0")}</span><Icon /><div><h2>{localize(scene.title, locale)}</h2><p>{localize(scene.subtitle, locale)}</p><small>{t("scenes.topics", { count: sceneCards(scene.id).length })}</small></div><span className="scene-route">{scene.routeCode}</span>
        </Link>
      </motion.div>;
    })}</div>
  </div>;
}

export function SceneDetailPage() {
  const { sceneId } = useParams(); const navigate = useNavigate(); const { t } = useTranslation();
  const state = useAppState(); const scene = sceneFor(sceneId ?? ""); const list = scene ? sceneCards(scene.id) : [];
  if (!scene) return <div className="page"><p>{t("scenes.empty")}</p></div>;
  return <div className="page list-page">
    <button type="button" className="back-link" onClick={() => navigate(-1)}><ArrowLeft />{t("common.back")}</button>
    <PageTitle eyebrow={scene.routeCode} title={localize(scene.title, state.locale)} body={localize(scene.subtitle, state.locale)} />
    <div className="editorial-list">{list.map((card, index) => <button key={card.id} type="button" className="snippet-row" onClick={() => { state.focusCard(card); navigate("/"); }}>
      <span className="snippet-index">{String(index + 1).padStart(2, "0")}</span><span><strong>{localize(card.title, state.locale)}</strong><small>{localize(card.hookLine, state.locale)}</small></span><i>{card.toneVariants[0]!.opener.text}</i><span className="snippet-arrow">↗</span>
    </button>)}</div>
  </div>;
}

