import i18n from "i18next";
import { initReactI18next } from "react-i18next";
import type { Locale } from "@smalltalk/contracts";

const en = {
  brandLine: "Conversation, less pressure.",
  nav: { today: "Today", scenes: "Scenes", practice: "Practice", trending: "Trending", saved: "Saved" },
  common: {
    close: "Close", done: "Done", back: "Back", all: "All", share: "Share", copy: "Copy",
    download: "Download", save: "Save", saved: "Saved", loading: "Loading", retry: "Try again",
    previous: "Previous", next: "Next", turns: "turns", partner: "Partner", me: "Me",
    english: "English", chinese: "中文", offline: "Offline mode",
  },
  today: {
    eyebrow: "TODAY'S ROUTE", title: "One conversation, less pressure.", flip: "Tap to reveal the route",
    flipBack: "Tap to return", suggested: "Suggested opener", stuck: "IF STUCK", sample: "Sample conversation",
    rescue: "Cold moment rescue", followUp: "Follow-up line", tone: "Say it in a different tone",
    changeTone: "Change tone", cardCount: "Card {{current}} of {{total}}", cardNav: "Choose a conversation card",
    openPractice: "Practice this line", shareCard: "Share this card",
  },
  scenes: {
    eyebrow: "SCENES", title: "Pick the room before the line.", topics: "{{count}} topics",
    empty: "No cards are available in this scene yet.", open: "Open {{scene}}",
  },
  practice: {
    eyebrow: "ENGLISH PRACTICE", title: "A quiet room to try the line.", voiceChat: "Voice chat",
    textMode: "Type", voiceMode: "Speak", typePlaceholder: "Type your next line…", send: "Send line",
    quickRescue: "Quick rescue lines", transcript: "Transcript", note: "Session note", thinking: "Partner is thinking…",
    start: "Starting the scene…", noCard: "Choose a card from Today or Scenes to begin.",
    englishDialogue: "English dialogue", chineseCoaching: "Chinese coaching", speak: "Speak", stop: "Stop",
    listening: "Listening…", transcribing: "Transcribing…", sending: "Sending…", speaking: "Partner speaking…",
    typeInstead: "Type instead", micDenied: "Microphone access is unavailable. You can keep practicing by typing.",
    unavailable: "Voice is unavailable in this browser. Type your line instead.", newSession: "New practice",
    shareRecap: "Share practice recap", fallback: "Cloud practice is unavailable, so a local practice partner stepped in.",
    resumeHint: "Continuing your last turn in this scene.",
  },
  trending: {
    eyebrow: "TRENDING", title: "What people are talking about.", empty: "Nothing trending here yet.",
    opener: "SUGGESTED OPENER", expand: "Reveal opener", collapse: "Hide opener", daysAgo: "{{count}} days ago", today: "Today",
  },
  savedPage: {
    eyebrow: "SAVED", title: "Keep the lines that sound like you.",
    subtitle: "Bookmarks, recent cards, and up to 40 practice sessions stay in this browser.",
    bookmarks: "Bookmarks", recent: "Recently viewed", sessions: "Recent practice",
    emptyBookmarks: "Save a card that feels like your voice. It will wait here.",
    emptySessions: "A few practice rounds will appear here.", emptyRecent: "Cards you open will appear here.",
    sessionNote: "A steady, low-pressure run.",
    export: "Export", delete: "Delete", exportAll: "Export all",
  },
  shareStudio: {
    title: "Share Studio", subtitle: "Compose a small ticket worth passing on.", card: "Card", recap: "Practice",
    template: "Template", aspect: "Format", tone: "Tone", content: "Content", ticket: "Ticket", quiet: "Quiet", bold: "Bold",
    feed: "4:5 Feed", story: "9:16 Story", translation: "Chinese translation", followUp: "Follow-up", rescue: "Rescue line",
    brand: "Smalltalk mark", dialogue: "Recent dialogue", copied: "Text copied", downloaded: "Poster downloaded",
    shareUnavailable: "Sharing is not available here. The poster was downloaded instead.", opener: "OPENER", recapLabel: "PRACTICE RECAP",
    sessionNote: "Session note", nextLine: "Next line", recentDialogue: "Recent dialogue",
  },
  errors: {
    generic: "That did not work. Your progress is still here—please try again.",
    network: "We could not reach the practice partner. Check your connection or keep going in local mode.",
    storage: "This browser could not save the latest change.",
  },
};

const zh = {
  brandLine: "让每一次开口，都少一点压力。",
  nav: { today: "今日", scenes: "场景", practice: "练习", trending: "热聊", saved: "收藏" },
  common: {
    close: "关闭", done: "完成", back: "返回", all: "全部", share: "分享", copy: "复制",
    download: "下载", save: "收藏", saved: "已收藏", loading: "载入中", retry: "再试一次",
    previous: "上一张", next: "下一张", turns: "轮对话", partner: "对方", me: "我",
    english: "English", chinese: "中文", offline: "离线模式",
  },
  today: {
    eyebrow: "今日路线", title: "一次对话，少一点压力。", flip: "轻点查看对话路线",
    flipBack: "轻点返回正面", suggested: "推荐开场", stuck: "冷场时", sample: "示例对话",
    rescue: "冷场救援", followUp: "下一句可以说", tone: "换一种语气表达",
    changeTone: "切换语气", cardCount: "第 {{current}} / {{total}} 张", cardNav: "选择一张对话卡",
    openPractice: "练习这句话", shareCard: "分享这张卡片",
  },
  scenes: {
    eyebrow: "场景", title: "先选空间，再找一句合适的话。", topics: "{{count}} 个话题",
    empty: "这个场景暂时还没有卡片。", open: "打开{{scene}}场景",
  },
  practice: {
    eyebrow: "英语口语练习", title: "在安静的空间里，放心试着开口。", voiceChat: "语音对话",
    textMode: "输入", voiceMode: "开口", typePlaceholder: "输入你的下一句英文…", send: "发送这句话",
    quickRescue: "快速救场句", transcript: "对话记录", note: "本轮建议", thinking: "对方正在思考…",
    start: "正在进入场景…", noCard: "先从“今日”或“场景”选择一张卡片。",
    englishDialogue: "英语对话", chineseCoaching: "中文建议", speak: "开始说话", stop: "停止",
    listening: "正在听…", transcribing: "正在识别…", sending: "正在发送…", speaking: "对方正在说话…",
    typeInstead: "改用文字", micDenied: "无法使用麦克风，你仍然可以通过输入文字继续练习。",
    unavailable: "当前浏览器不支持语音，请改用文字练习。", newSession: "重新练习",
    shareRecap: "分享练习回顾", fallback: "云端练习暂不可用，已切换到本地练习伙伴。",
    resumeHint: "继续这个场景里上一轮对话。",
  },
  trending: {
    eyebrow: "正在热聊", title: "人们最近在聊什么。", empty: "这个标签下暂时没有话题。",
    opener: "推荐开场", expand: "查看开场句", collapse: "收起开场句", daysAgo: "{{count}} 天前", today: "今天",
  },
  savedPage: {
    eyebrow: "收藏", title: "把像你的表达留在身边。",
    subtitle: "书签、浏览记录和最多 40 轮练习只保存在当前浏览器。",
    bookmarks: "书签", recent: "最近浏览", sessions: "最近练习",
    emptyBookmarks: "收藏一句真正像你的表达，它会在这里等你。",
    emptySessions: "完成几轮练习后，记录会出现在这里。", emptyRecent: "你打开过的卡片会出现在这里。",
    sessionNote: "稳定、轻松的一轮练习。",
    export: "导出", delete: "删除", exportAll: "全部导出",
  },
  shareStudio: {
    title: "分享工作室", subtitle: "把一句好开场，排成值得分享的小票根。", card: "卡片", recap: "练习",
    template: "模板", aspect: "尺寸", tone: "语气", content: "内容", ticket: "票根", quiet: "留白", bold: "醒目",
    feed: "4:5 动态", story: "9:16 故事", translation: "中文译文", followUp: "下一句", rescue: "救场句",
    brand: "Smalltalk 标识", dialogue: "近期对话", copied: "文字已复制", downloaded: "海报已下载",
    shareUnavailable: "当前环境无法直接分享，已为你下载海报。", opener: "英语开场", recapLabel: "练习回顾",
    sessionNote: "本轮建议", nextLine: "下一句", recentDialogue: "近期对话",
  },
  errors: {
    generic: "操作没有完成，但你的进度仍在。请再试一次。",
    network: "暂时联系不上练习伙伴。请检查网络，或继续使用本地模式。",
    storage: "浏览器未能保存刚才的改动。",
  },
};

export const storedLocale = (): Locale => {
  const saved = window.localStorage.getItem("smalltalk.locale");
  if (saved === "en" || saved === "zh-CN") return saved;
  return navigator.language.toLowerCase().startsWith("zh") ? "zh-CN" : "en";
};

void i18n.use(initReactI18next).init({
  resources: { en: { translation: en }, "zh-CN": { translation: zh } },
  lng: storedLocale(),
  fallbackLng: "en",
  showSupportNotice: false,
  interpolation: { escapeValue: false },
});

export async function setLocale(locale: Locale) {
  window.localStorage.setItem("smalltalk.locale", locale);
  document.documentElement.lang = locale;
  await i18n.changeLanguage(locale);
}

document.documentElement.lang = storedLocale();
export default i18n;
