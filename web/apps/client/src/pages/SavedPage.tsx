import { Bookmark, Clock3, Download, MessageCircleMore, Trash2 } from "lucide-react";
import { useNavigate } from "react-router-dom";
import { useTranslation } from "react-i18next";
import { cards, localize, sceneFor } from "../content";
import { downloadExport, exportSessions } from "../db";
import { PageTitle } from "../components/PageTitle";
import { useAppState } from "../state";

export function SavedPage() {
  const { t } = useTranslation();
  const navigate = useNavigate();
  const state = useAppState();
  const saved = [...state.savedCardIds].map((id) => cards.find((card) => card.id === id)).filter(Boolean);
  const recent = state.recentCardIds.slice(0, 6).map((id) => cards.find((card) => card.id === id)).filter(Boolean);
  const open = (card: (typeof cards)[number]) => { state.focusCard(card); navigate("/"); };

  async function exportAll() {
    downloadExport(await exportSessions(state.sessions));
  }

  return (
    <div className="page list-page">
      <PageTitle eyebrow={t("savedPage.eyebrow")} title={t("savedPage.title")} body={t("savedPage.subtitle")} />
      <SavedSection
        icon={<Bookmark />}
        title={t("savedPage.bookmarks")}
        empty={t("savedPage.emptyBookmarks")}
        items={saved.map((card) => ({
          id: card!.id,
          title: localize(card!.title, state.locale),
          detail: card!.toneVariants[0]!.opener.text,
          action: () => open(card!),
        }))}
      />
      <SavedSection
        icon={<Clock3 />}
        title={t("savedPage.recent")}
        empty={t("savedPage.emptyRecent")}
        items={recent.map((card) => ({
          id: card!.id,
          title: localize(card!.title, state.locale),
          detail: localize(sceneFor(card!.scene)!.title, state.locale),
          action: () => open(card!),
        }))}
      />
      <SavedSection
        icon={<MessageCircleMore />}
        title={t("savedPage.sessions")}
        empty={t("savedPage.emptySessions")}
        actionLabel={state.sessions.length ? t("savedPage.exportAll") : undefined}
        onAction={state.sessions.length ? () => void exportAll() : undefined}
        items={state.sessions.map((session) => {
          const card = cards.find((item) => item.id === session.cardId);
          if (!card) return null;
          return {
            id: session.id,
            title: localize(card.title, state.locale),
            detail: `${session.messages.length} ${t("common.turns")} · ${session.feedbackSummary ?? t("savedPage.sessionNote")}`,
            action: () => {
              state.resumeSession(session);
              navigate("/practice");
            },
            onExport: () => void exportSessions([session]).then(downloadExport),
            onDelete: () => void state.deleteSession(session.id),
          };
        }).filter((item): item is NonNullable<typeof item> => item !== null)}
      />
    </div>
  );
}

function SavedSection({
  icon,
  title,
  empty,
  items,
  actionLabel,
  onAction,
}: {
  icon: React.ReactNode;
  title: string;
  empty: string;
  actionLabel?: string;
  onAction?: () => void;
  items: {
    id: string;
    title: string;
    detail: string;
    action(): void;
    onExport?: () => void;
    onDelete?: () => void;
  }[];
}) {
  const { t } = useTranslation();
  return (
    <section className="saved-section">
      <header>
        <span>{icon}</span>
        <h2>{title}</h2>
        <small>{String(items.length).padStart(2, "0")}</small>
        {actionLabel && onAction ? (
          <button type="button" className="text-action header-action" onClick={onAction}>
            <Download />{actionLabel}
          </button>
        ) : null}
      </header>
      {items.length ? (
        <div>
          {items.map((item) => (
            <div className="saved-row" key={item.id}>
              <button type="button" onClick={item.action}>
                <strong>{item.title}</strong>
                <span>{item.detail}</span>
                <i>↗</i>
              </button>
              {(item.onExport || item.onDelete) && (
                <div className="saved-row-actions">
                  {item.onExport && (
                    <button type="button" className="icon-quiet" onClick={item.onExport} aria-label={t("savedPage.export")}>
                      <Download />
                    </button>
                  )}
                  {item.onDelete && (
                    <button type="button" className="icon-quiet danger" onClick={item.onDelete} aria-label={t("savedPage.delete")}>
                      <Trash2 />
                    </button>
                  )}
                </div>
              )}
            </div>
          ))}
        </div>
      ) : (
        <p className="empty-copy">{empty}</p>
      )}
    </section>
  );
}
