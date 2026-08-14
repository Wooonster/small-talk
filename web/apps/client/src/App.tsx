import { useEffect, useState } from "react";
import { Navigate, Route, Routes, useLocation } from "react-router-dom";
import { useTranslation } from "react-i18next";
import { AppNavigation, MobileHeader } from "./components/Navigation";
import { TodayPage } from "./pages/TodayPage";
import { ScenesPage, SceneDetailPage } from "./pages/ScenesPage";
import { PracticePage } from "./pages/PracticePage";
import { TrendingPage } from "./pages/TrendingPage";
import { SavedPage } from "./pages/SavedPage";

export function App() {
  const { t } = useTranslation();
  const [online, setOnline] = useState(navigator.onLine);
  useEffect(() => {
    const update = () => setOnline(navigator.onLine);
    addEventListener("online", update); addEventListener("offline", update);
    return () => { removeEventListener("online", update); removeEventListener("offline", update); };
  }, []);

  return (
    <div className="app-shell">
      <ScrollToTop />
      <div className="ambient-paper" aria-hidden="true" />
      <MobileHeader />
      <AppNavigation />
      {!online && <div className="offline-banner" role="status">{t("common.offline")}</div>}
      <main id="main-content" className="main-content">
        <Routes>
          <Route path="/" element={<TodayPage />} />
          <Route path="/scenes" element={<ScenesPage />} />
          <Route path="/scenes/:sceneId" element={<SceneDetailPage />} />
          <Route path="/practice" element={<PracticePage />} />
          <Route path="/trending" element={<TrendingPage />} />
          <Route path="/saved" element={<SavedPage />} />
          <Route path="*" element={<Navigate to="/" replace />} />
        </Routes>
      </main>
    </div>
  );
}

function ScrollToTop() {
  const { pathname } = useLocation();
  useEffect(() => { window.scrollTo({ top: 0, left: 0, behavior: "auto" }); }, [pathname]);
  return null;
}
