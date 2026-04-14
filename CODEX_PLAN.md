# Smalltalk iOS App v1 Plan

## Summary
做一个以“票据式 small talk 卡片”为核心的 iOS app，第一眼先靠内容与视觉吸引用户，第一用法是快速浏览和收藏话题，第二用法是进入场景库找合适开场，第三用法是基于某张卡片进入 AI 陪练。产品调性参考你给的装置图，主视觉采用 `ticket / transit pass / hanging card` 语言，不做传统学习工具感界面。

## Key Changes
### Core experience
- 首页只突出 1 张主卡片，默认展示一个话题标题与一句钩子文案。
- 点击卡片翻面，显示该话题的示例对话，结构为 `开场 -> 对方回应 -> 你的跟进`，控制在 3-5 轮内，保持可一眼读完。
- 左右滑动切换卡片，上下轻扫可切换同一场景下的相近话题。
- 卡片底部固定 3 个轻操作：`收藏`、`换个说法`、`去练习`。

### Information architecture
- 底部导航定为 4 个入口：`Today`、`Scenes`、`Practice`、`Saved`。
- `Today`：每日推荐 1 张“Ticket to Talk”，强化记忆点和回访理由。
- `Scenes`：按办公室、咖啡店、聚会、初次见面、约会、旅行、邻里等场景筛选卡片。
- `Practice`：基于当前卡片进入 AI 对话陪练，AI 扮演对方，练习接话与续聊。
- `Saved`：收藏卡片、最近练习、常用开场白。

### Features to add beyond your current idea
- `冷场救援`：每张卡片附 2-3 条“如果对方只回了一句，下一句怎么接”。
- `换个语气`：同一话题支持 `自然 / 幽默 / 礼貌 / 轻松` 四种表达风格。
- `双语切换`：同一张卡支持中文理解 + 英文表达，适合中英 small talk。
- `场景过滤`：按关系远近、正式程度、对话时长筛选话题。
- `踩雷提醒`：对敏感话题给出一句“别这样问/这样说更自然”。
- `连续练习`：练完后生成一个简单反馈，例如“你问得自然，但跟进偏短”。

### Public interfaces / data model
- `TopicCard`
  - `id`
  - `title`
  - `hookLine`
  - `scene`
  - `toneTags`
  - `difficulty`
  - `languageMode`
- `DialogueTurn`
  - `speaker`
  - `text`
  - `translation?`
  - `intentLabel?`
- `RescuePrompt`
  - `id`
  - `cardId`
  - `situation`
  - `suggestedReply`
- `PracticeSession`
  - `id`
  - `cardId`
  - `persona`
  - `history`
  - `feedbackSummary`
- `SavedItem`
  - `cardId`
  - `savedAt`
  - `lastPracticedAt?`

### v1 scope boundary
- v1 先做 `内置精选内容库 + AI 陪练`，不做开放式“任意生成新卡片”入口。
- v1 不做登录与跨设备同步，只保留本地收藏、最近浏览、练习记录。
- v1 不做完整课程体系，避免把产品做成英语教学 app。
- v1 不做社区、发帖、真人匹配等社交功能。

## Test Plan
- 首页首屏打开时，用户能在 3 秒内理解“这是一张可翻面的 small talk 票据卡片”。
- 点击卡片时，正反面切换清晰，用户不会误以为跳转到了新页面。
- 左右滑动切卡稳定，不与翻面手势冲突。
- 从任意卡片进入练习后，AI 明确知道当前场景和话题，不会答非所问。
- 双语内容中，中文解释与英文表达语义一致，不出现直译腔。
- 收藏、最近浏览、最近练习重启 app 后仍可恢复。
- 场景筛选后，卡片内容与场景标签一致，不出现错配。
- 新用户首次使用不需要教程也能完成：看卡片、翻面、切换、收藏、开始一次练习。

## Assumptions
- 技术路线默认采用 `SwiftUI` 做 iOS 首版，优先保证卡片动效和浏览流畅度。
- 视觉方向默认采用 `ticket installation` 风格：纸票、通勤、悬挂卡牌、清爽高识别色系。
- 目标用户默认为 20-35 岁，希望在日常社交、陌生场合、轻英语表达中更自然开口的人群。
- 内容策略默认先人工策划高质量卡片，再把 AI 用于“围绕卡片的陪练和反馈”，而不是一开始就无限生成内容。
