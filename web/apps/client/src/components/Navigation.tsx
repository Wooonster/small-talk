import { Bookmark, ChartNoAxesColumnIncreasing, Grid2X2, MessageCircleMore, Ticket } from "lucide-react";
import { NavLink } from "react-router-dom";
import { useTranslation } from "react-i18next";
import { LanguageSwitch } from "./LanguageSwitch";

const items = [
  ["/", "nav.today", Ticket], ["/scenes", "nav.scenes", Grid2X2], ["/practice", "nav.practice", MessageCircleMore],
  ["/trending", "nav.trending", ChartNoAxesColumnIncreasing], ["/saved", "nav.saved", Bookmark],
] as const;

export function Brand() {
  const { t } = useTranslation();
  return <NavLink className="brand" to="/" aria-label="Smalltalk"><span className="brand-mark"><Ticket /></span><span><strong>Smalltalk</strong><small>{t("brandLine")}</small></span></NavLink>;
}

export function AppNavigation() {
  const { t } = useTranslation();
  return (
    <>
      <header className="desktop-header">
        <Brand />
        <nav aria-label="Primary navigation">
          {items.map(([to, label, Icon]) => <NavLink key={to} to={to} end={to === "/"} className={({ isActive }) => isActive ? "nav-link is-active" : "nav-link"}><Icon /><span>{t(label)}</span></NavLink>)}
        </nav>
        <LanguageSwitch />
      </header>
      <nav className="mobile-nav" aria-label="Primary navigation">
        {items.map(([to, label, Icon]) => <NavLink key={to} to={to} end={to === "/"} className={({ isActive }) => isActive ? "mobile-nav-link is-active" : "mobile-nav-link"}><Icon /><span>{t(label)}</span></NavLink>)}
      </nav>
    </>
  );
}

export function MobileHeader() {
  return <header className="mobile-header"><Brand /><LanguageSwitch /></header>;
}

