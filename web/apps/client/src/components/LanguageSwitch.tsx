import { useTranslation } from "react-i18next";
import { useAppState } from "../state";

export function LanguageSwitch() {
  const { t } = useTranslation();
  const { locale, setLocale } = useAppState();
  return (
    <div className="language-switch" role="group" aria-label={`${t("common.english")} / ${t("common.chinese")}`}>
      <button type="button" className={locale === "en" ? "is-active" : ""} aria-pressed={locale === "en"} onClick={() => void setLocale("en")}>EN</button>
      <button type="button" className={locale === "zh-CN" ? "is-active" : ""} aria-pressed={locale === "zh-CN"} onClick={() => void setLocale("zh-CN")}>中文</button>
    </div>
  );
}

