export const changelogData = {
  project: {
    name: "Smalltalk",
    subtitle: {
      en: "A ticket-shaped build log for the app's evolving conversation system.",
      zh: "一份票据式构建时间线，记录这个对话应用如何一步步长出来。"
    },
    deck: {
      en: "From the first Codex plan to the widget-ready v2 sprint, this timeline tracks what shipped, why it mattered, and what heuristics the model locked in each round.",
      zh: "从最初的 Codex 方案到带 Widget 的 v2 冲刺，这条时间线记录了每一轮到底做了什么、为什么重要，以及模型在每次迭代里沉淀下来的启发式经验。"
    }
  },
  labels: {
    en: {
      timeline: "Build Timeline",
      heuristics: "Model Heuristics",
      stories: "Stories Shipped",
      milestones: "milestones",
      pillars: "pillars",
      surfaces: "App Surfaces",
      provenance: "Sources",
      delta: "Current Delta",
      noDelta: "No change against the latest archive.",
      compared: "Compared current PRD against latest archived PRD",
      status: "Status",
      archived: "Archived PRD",
      current: "Current PRD",
      plan: "Initial Plan",
      derived: "Derived Notes",
      lane: "Lane",
      exactMatch: "Exact match",
      navSummary: "Summary",
      navTimeline: "Timeline",
      navDelta: "Delta"
    },
    zh: {
      timeline: "构建时间线",
      heuristics: "模型启发式经验",
      stories: "已交付故事",
      milestones: "个里程碑",
      pillars: "个支柱",
      surfaces: "影响界面",
      provenance: "来源",
      delta: "当前差异",
      noDelta: "当前 PRD 与最新归档版本没有差异。",
      compared: "对比对象：当前 PRD 与最新归档 PRD",
      status: "状态",
      archived: "归档 PRD",
      current: "当前 PRD",
      plan: "初始方案",
      derived: "提炼说明",
      lane: "分线",
      exactMatch: "完全一致",
      navSummary: "总览",
      navTimeline: "时间线",
      navDelta: "差异"
    }
  },
  comparison: {
    status: "no-delta",
    archivedRef: "archive/2026-04-15-v2-features/prd.json",
    currentRef: "archive/2026-04-15-v2-features/prd.json",
    title: {
      en: "Current PRD vs Latest Archive",
      zh: "当前 PRD 与最新归档版本"
    },
    summary: {
      en: "The live PRD is an exact copy of the latest archived v2 feature sprint. No new stories were added and no acceptance criteria changed.",
      zh: "当前在用的 PRD 与最新归档的 v2 功能冲刺版本完全一致，没有新增故事，也没有修改验收条件。"
    },
    bullets: [
      {
        en: "18 stories remain in scope, covering data layer, practice fixes, scenes, trending, and widget work.",
        zh: "范围仍然是 18 个故事，覆盖数据层、Practice 修复、Scenes、Trending 和 Widget 五条主线。"
      },
      {
        en: "This means the timeline's latest shipped sprint is also the latest specified sprint.",
        zh: "这意味着时间线里最新一轮已实现的冲刺，也同时是目前最新的规格版本。"
      }
    ]
  },
  milestones: [
    {
      id: "v2-sprint",
      date: "2026-04-15",
      badge: {
        en: "Release 02",
        zh: "版本 02"
      },
      metric: {
        count: 18,
        label: {
          en: "stories",
          zh: "个故事"
        }
      },
      title: {
        en: "V2 expanded the app into five shipping lanes",
        zh: "V2 把应用扩展成五条并行交付主线"
      },
      summary: {
        en: "The v2 sprint moved beyond polish into structure: a store-backed data layer, stronger Practice ergonomics, a redesigned Scenes tab, a new Trending feed, and a medium home-screen widget with deep links.",
        zh: "v2 冲刺不再只是打磨，而是结构升级：引入 store 化数据层、增强 Practice 交互、重做 Scenes、新增 Trending feed，并交付带深链的中尺寸首页 Widget。"
      },
      surfaces: [
        { en: "Data Layer", zh: "数据层" },
        { en: "Practice", zh: "Practice" },
        { en: "Scenes", zh: "Scenes" },
        { en: "Trending", zh: "Trending" },
        { en: "Widget", zh: "Widget" }
      ],
      sources: [
        { kind: "archived", path: "archive/2026-04-15-v2-features/prd.json" },
        { kind: "derived", path: "archive/2026-04-15-v2-features/prd-00-mock-data-layer.md" },
        { kind: "derived", path: "archive/2026-04-15-v2-features/prd-01-practice-tab-fixes.md" },
        { kind: "derived", path: "archive/2026-04-15-v2-features/prd-02-scenes-redesign.md" },
        { kind: "derived", path: "archive/2026-04-15-v2-features/prd-03-trending-tab.md" },
        { kind: "derived", path: "archive/2026-04-15-v2-features/prd-04-home-widget.md" }
      ],
      storyGroups: [
        {
          title: { en: "Mock Data Layer", zh: "Mock 数据层" },
          lane: "PRD-00",
          items: [
            {
              en: "Moved the card catalog into CardStore and established store-shaped access patterns for cards and future trending data.",
              zh: "把卡片目录迁入 CardStore，建立面向 store 的访问模式，为未来的 trending 数据也预留好形状。"
            },
            {
              en: "Removed direct raw-array handling so the app now reads from a canonical content source.",
              zh: "去掉对原始数组的直接操作，让应用统一从单一内容源读取。"
            }
          ]
        },
        {
          title: { en: "Practice Fixes", zh: "Practice 修复" },
          lane: "PRD-01",
          items: [
            {
              en: "Added tap-outside and scroll-to-dismiss keyboard behavior, then switched the input surfaces to adaptive system backgrounds for dark mode.",
              zh: "补上了点空白区域收起键盘和滚动收起键盘的行为，同时把输入区换成自适应系统背景，修复深色模式可读性。"
            }
          ]
        },
        {
          title: { en: "Scenes Redesign", zh: "Scenes 重设计" },
          lane: "PRD-02",
          items: [
            {
              en: "Rebuilt Scenes from a filter rail into a tile grid, then added a dedicated scene detail screen that routes cards back into Today.",
              zh: "把 Scenes 从筛选 rail 改造成场景宫格，并补上专门的场景详情页，把选中的卡片再导回 Today。"
            }
          ]
        },
        {
          title: { en: "Trending Feed", zh: "Trending 动态页" },
          lane: "PRD-03",
          items: [
            {
              en: "Added a fifth tab with curated topical conversation hooks, tag filters, and expandable openers in a more editorial layout.",
              zh: "新增第五个 Tab，用更像 editorial feed 的布局承载热点话题、标签筛选和可展开的开场建议。"
            }
          ]
        },
        {
          title: { en: "Home Widget", zh: "首页 Widget" },
          lane: "PRD-04",
          items: [
            {
              en: "Shared card data via App Group defaults, generated a three-hour widget timeline, and deep-linked the medium widget straight into Practice.",
              zh: "通过 App Group 共享卡片数据，生成每三小时更新的 Widget 时间线，并把中尺寸 Widget 直接深链到 Practice。"
            }
          ]
        }
      ],
      heuristics: [
        {
          text: {
            en: "Refactors are safer when the content store shape is defined before views change. CardStore and TrendingStore created a stable seam for future growth.",
            zh: "先定义内容 store 形状，再改视图，重构风险会低很多。CardStore 和 TrendingStore 提前做出了可扩展的边界。"
          },
          sources: ["archive/2026-04-15-v2-features/prd.json", "archive/2026-04-15-v2-features/prd-00-mock-data-layer.md"]
        },
        {
          text: {
            en: "On iOS, ergonomic fixes should lean on native behaviors first: simultaneous tap gestures and scrollDismissesKeyboard beat custom keyboard logic.",
            zh: "在 iOS 里，交互修复应优先依赖系统原生行为：simultaneous tap 手势和 scrollDismissesKeyboard 比自定义键盘逻辑更稳。"
          },
          sources: ["archive/2026-04-15-v2-features/prd.json", "archive/2026-04-15-v2-features/prd-01-practice-tab-fixes.md"]
        },
        {
          text: {
            en: "When a tab has a different job, give it a different layout language. Scenes became a grid, while Trending became a feed.",
            zh: "当一个 Tab 的任务不同，视觉组织也应该不同。Scenes 适合宫格，Trending 适合信息流。"
          },
          sources: ["archive/2026-04-15-v2-features/prd-02-scenes-redesign.md", "archive/2026-04-15-v2-features/prd-03-trending-tab.md"]
        },
        {
          text: {
            en: "Widget work is not just UI work. Shared storage, deterministic refresh windows, and deep-link routing are the real product glue.",
            zh: "Widget 不只是界面工作，真正把体验粘起来的是共享存储、确定性的刷新窗口和深链路由。"
          },
          sources: ["archive/2026-04-15-v2-features/prd.json", "archive/2026-04-15-v2-features/prd-04-home-widget.md"]
        }
      ]
    },
    {
      id: "mvp-polish",
      date: "2026-04-14",
      badge: {
        en: "Release 01",
        zh: "版本 01"
      },
      metric: {
        count: 6,
        label: {
          en: "stories",
          zh: "个故事"
        }
      },
      title: {
        en: "MVP polish turned the concept into a daily habit surface",
        zh: "MVP 打磨把概念变成了可日常使用的习惯界面"
      },
      summary: {
        en: "The first archived release tightened the card proportions, surfaced bilingual controls, made the daily card deterministic, and gave Practice a stronger feedback loop.",
        zh: "第一份归档版本完成了关键打磨：修正卡片比例、补上双语控制、把每日卡片固定下来，并让 Practice 有了更清晰的反馈闭环。"
      },
      surfaces: [
        { en: "Today", zh: "Today" },
        { en: "Practice", zh: "Practice" },
        { en: "Ticket Card", zh: "Ticket Card" }
      ],
      sources: [
        { kind: "archived", path: "archive/2026-04-14-mvp-polish/prd.json" }
      ],
      storyGroups: [
        {
          title: { en: "Card Shape & Layout", zh: "卡片形态与布局" },
          items: [
            {
              en: "Resized the ticket and made it portrait-oriented so the core card fits naturally on iPhone screens.",
              zh: "把票据卡改成更适合手机的竖向比例，让核心内容自然落在 iPhone 视口里。"
            },
            {
              en: "Reduced oversized typography so the card, tone rail, and actions stay visible without awkward scrolling.",
              zh: "收紧过大的字号，避免为了看到卡片、语气 rail 和操作按钮而被迫滚动。"
            }
          ]
        },
        {
          title: { en: "Daily Ritual & Bilingual Use", zh: "每日仪式感与双语使用" },
          items: [
            {
              en: "Pinned Today to one daily card instead of reopening on the last-viewed card.",
              zh: "Today 不再回到上次浏览的卡片，而是固定展示当天的每日卡片。"
            },
            {
              en: "Added a ZH / EN toggle on the card back so dialogue translations become optional, not always-on clutter.",
              zh: "在卡背加入 ZH / EN 切换，让对话翻译变成可选层，而不是常驻噪音。"
            }
          ]
        },
        {
          title: { en: "Practice Reinforcement", zh: "Practice 强化" },
          items: [
            {
              en: "Added a feedback summary card after enough messages and exposed one rescue line on the card front before users flip.",
              zh: "在消息达到一定量后显示反馈摘要卡，同时在卡片正面提前露出一条救援句。"
            }
          ]
        }
      ],
      heuristics: [
        {
          text: {
            en: "When the hero object is the whole product pitch, screen fit is a product problem, not just a visual polish task.",
            zh: "当主卡片本身就是产品核心表达时，适配屏幕不是视觉细节，而是产品问题。"
          },
          sources: ["archive/2026-04-14-mvp-polish/prd.json"]
        },
        {
          text: {
            en: "Bilingual support should be revealable, not permanent. Optional translation preserves confidence for both learners and fluent users.",
            zh: "双语支持应该是按需揭示，而不是永久常驻；可切换翻译才能同时服务理解型和表达型用户。"
          },
          sources: ["archive/2026-04-14-mvp-polish/prd.json"]
        },
        {
          text: {
            en: "Practice feels more useful once the UI returns a compact reflection, even if the underlying provider is still mock-based.",
            zh: "即便底层还是 mock provider，只要界面能给出一段简洁反馈，Practice 的价值感就会明显上升。"
          },
          sources: ["archive/2026-04-14-mvp-polish/prd.json"]
        }
      ]
    },
    {
      id: "genesis",
      date: "2026-04",
      badge: {
        en: "Genesis",
        zh: "起点"
      },
      metric: {
        count: 4,
        label: {
          en: "pillars",
          zh: "个支柱"
        }
      },
      title: {
        en: "Ticket to Talk became the product frame",
        zh: "“Ticket to Talk” 确立为产品母体"
      },
      summary: {
        en: "The first Codex plan fixed the app's identity: one hero ticket card, four tabs, curated bilingual content, and AI wrapped around practice instead of replacing content design.",
        zh: "最初的 Codex 方案先把产品身份钉死了：单张主票据卡、四个底部 Tab、精选双语内容，以及“AI 围绕练习服务，而不是取代内容设计”的方向。"
      },
      surfaces: [
        { en: "Today", zh: "Today" },
        { en: "Scenes", zh: "Scenes" },
        { en: "Practice", zh: "Practice" },
        { en: "Saved", zh: "Saved" }
      ],
      sources: [
        { kind: "plan", path: "CODEX_PLAN.md" }
      ],
      storyGroups: [
        {
          title: { en: "Core Experience", zh: "核心体验" },
          items: [
            {
              en: "Lead with a single ticket card that flips between opener and sample dialogue.",
              zh: "首屏只突出一张票据卡，翻面在开场白与示例对话之间切换。"
            },
            {
              en: "Use left-right card browsing and light actions for save, rephrase, and practice.",
              zh: "用左右切卡和轻量操作承载收藏、换说法、去练习。"
            }
          ]
        },
        {
          title: { en: "Product Shape", zh: "产品形态" },
          items: [
            {
              en: "Organize the app around Today, Scenes, Practice, and Saved instead of a lesson-based curriculum.",
              zh: "产品结构围绕 Today、Scenes、Practice、Saved，而不是课程式学习路径。"
            },
            {
              en: "Keep content curated and scenario-led before adding any open-ended generation entry points.",
              zh: "先用人工策划、场景驱动的内容打底，再考虑开放式生成入口。"
            }
          ]
        }
      ],
      heuristics: [
        {
          text: {
            en: "A strong first-screen metaphor matters more than feature breadth. The ticket object is the mental model.",
            zh: "第一屏的强隐喻比功能堆叠更重要，票据卡本身就是用户的认知模型。"
          },
          sources: ["CODEX_PLAN.md"]
        },
        {
          text: {
            en: "AI works best here as a practice layer around curated cards, not as the initial source of everything.",
            zh: "在这个产品里，AI 最适合包裹在精选卡片之外做练习层，而不是一开始就承担全部内容来源。"
          },
          sources: ["CODEX_PLAN.md"]
        },
        {
          text: {
            en: "The UI must avoid 'learning tool' aesthetics and stay closer to transit tickets, hanging cards, and tactile paper surfaces.",
            zh: "界面必须远离传统学习工具感，更贴近通勤票据、悬挂牌和纸质触感。"
          },
          sources: ["CODEX_PLAN.md"]
        }
      ]
    }
  ]
}
