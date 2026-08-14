export const changelogData = {
  project: {
    name: "Smalltalk",
    subtitle: {
      en: "A ticket-shaped build log for the app's evolving conversation system.",
      zh: "一份票据式构建时间线，记录这个对话应用如何一步步长出来。"
    },
    deck: {
      en: "From the first Codex plan to the widget sprint, the auth detour, and the sudden content-scale-up, this timeline tracks what shipped, what got removed, and what the developer brain seemed to learn each round.",
      zh: "从最初的 Codex 方案，到 Widget 冲刺、auth 岔路，再到突然扩容的内容宇宙，这条时间线记录每轮做了什么、删了什么，以及开发者脑内大概发生了什么。"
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
      commit: "Git Commit",
      code: "Code",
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
      commit: "Git 提交",
      code: "代码",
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
    status: "code-led-delta",
    archivedRef: "archive/2026-04-15-v2-features/prd.json",
    currentRef: "git HEAD 4dccee0 + archive/2026-04-21-auth-system/prd.json",
    statusLabel: {
      en: "Code-led delta",
      zh: "代码先行差异"
    },
    statusText: {
      en: "The archived v2 PRD is still the latest stable product spec, but main now carries a later content expansion and the history records an auth branch that was intentionally removed.",
      zh: "最新稳定产品规格仍停在归档的 v2 PRD，但 main 已经出现后续内容扩容；git 历史里也记录了一次已被主动移出的 auth 分支。"
    },
    title: {
      en: "Current Code vs Latest Stable Archive",
      zh: "当前代码与最新稳定归档"
    },
    summary: {
      en: "The project has moved in two code-first directions since the v2 archive: one branch explored full local-first authentication and then stepped off main; the current HEAD expands conversation coverage and makes Today navigation work for a much larger card catalog.",
      zh: "自 v2 归档后，项目发生了两类代码先行变化：一条分支探索了完整本地优先登录系统，随后退出 main；当前 HEAD 则把对话覆盖面显著扩宽，并让 Today 的切卡方式适配更大的卡片目录。"
    },
    bullets: [
      {
        en: "New: SceneType now spans 20 contexts, CardStore serves 212 cards, and TrendingStore holds 51 topical prompts across X, Reddit, and Xiaohongshu-style sources.",
        zh: "新增：SceneType 扩到 20 个场景，CardStore 提供 212 张卡，TrendingStore 收纳 51 条来自 X、Reddit、小红书风格来源的话题 prompt。"
      },
      {
        en: "Changed: the tiny dot pager on Today became a long-press scrubber, because a 212-card catalog makes the old 'tap through the dots' idea feel charmingly optimistic.",
        zh: "修改：Today 上小巧的点状分页器变成长按拖动 scrubber，因为 212 张卡片面前，原来的“一个个点过去”显得过于乐观。"
      },
      {
        en: "Removed from current main: the auth system, auth screens, Keychain/session plumbing, SQLite provider, and Apple sign-in wiring that were explored in the archived auth plan.",
        zh: "从当前 main 移出：auth 系统、登录界面、Keychain/session 管线、SQLite provider，以及归档 auth 计划中探索过的 Apple 登录链路。"
      }
    ]
  },
  milestones: [
    {
      id: "content-expansion-and-scrubber",
      date: "2026-05-22",
      badge: {
        en: "Release 03",
        zh: "版本 03"
      },
      metric: {
        count: 212,
        label: {
          en: "cards",
          zh: "张卡"
        }
      },
      title: {
        en: "The app stopped pretending the catalog was small",
        zh: "应用终于不再假装卡片目录很小"
      },
      summary: {
        en: "Commit 4dccee0 pushed Smalltalk from a neat demo deck into a broad conversation catalog: 20 scenes, 200 generated topic cards layered over the original 12, 51 fresher trending prompts, and a Today scrubber built for hands that do not want to tap through a tiny galaxy of dots.",
        zh: "4dccee0 这一刀把 Smalltalk 从整洁 demo deck 推向更宽的对话目录：20 个场景、原有 12 张手写卡外再叠 200 张生成话题卡、51 条更贴近当下的 Trending prompt，以及一个终于能承受大目录的 Today scrubber。"
      },
      surfaces: [
        { en: "Today", zh: "Today" },
        { en: "Scenes", zh: "Scenes" },
        { en: "CardStore", zh: "CardStore" },
        { en: "Trending", zh: "Trending" }
      ],
      sources: [
        { kind: "commit", path: "4dccee0 Expand topics and refine card scrubber" },
        { kind: "code", path: "Smalltalk/Models.swift" },
        { kind: "code", path: "Smalltalk/Data/CardStore.swift" },
        { kind: "code", path: "Smalltalk/Data/TrendingStore.swift" },
        { kind: "code", path: "Smalltalk/Views/TodayView.swift" }
      ],
      storyGroups: [
        {
          title: { en: "New Scene Surface", zh: "新增场景面" },
          lane: "HEAD",
          items: [
            {
              en: "SceneType grew from the v2-era six contexts to 20, adding commute, gym, neighborhood, family, classroom, conference, online, gaming, shopping, wellness, sports, music, pets, weekend, and their matching route codes and SF Symbols.",
              zh: "SceneType 从 v2 时代的 6 个上下文扩到 20 个，新增 commute、gym、neighborhood、family、classroom、conference、online、gaming、shopping、wellness、sports、music、pets、weekend，并补齐 route code 与 SF Symbol。"
            },
            {
              en: "This is the moment the product starts sounding less like 'conversation help at parties' and more like 'a pocket index of socially survivable moments.'",
              zh: "从这里开始，产品不再只是“派对聊天帮手”，而更像一本随身携带的“可社交生还场景索引”。"
            }
          ]
        },
        {
          title: { en: "Generated Card Layer", zh: "生成卡片层" },
          lane: "ADD",
          items: [
            {
              en: "CardStore now combines baseCards with generatedCards, creating 200 extra cards from 20 scene seeds with 10 titles each, while preserving the older handcrafted cards as the product's tone anchor.",
              zh: "CardStore 现在把 baseCards 与 generatedCards 合并：20 个场景 seed 各带 10 个 title，共生成 200 张额外卡片，同时保留旧的手写卡作为语气锚点。"
            },
            {
              en: "The developer mood reads like: 'The demo feels good; now make it stop running out of things to say after lunch.'",
              zh: "开发者心理活动大概是：“demo 手感不错；现在让它别在午饭后就没话可说。”"
            }
          ]
        },
        {
          title: { en: "Trending Re-cut", zh: "Trending 重新剪辑" },
          lane: "MOD",
          items: [
            {
              en: "TrendingStore replaced the old eight evergreen curated topics with 51 more time-sensitive prompts spanning X trends, Reddit threads, Xiaohongshu 618 shopping/outdoor signals, sports, music, money, fashion, wellness, and AI-web chatter.",
              zh: "TrendingStore 把旧的 8 条 evergreen curated topic 换成 51 条更有时效性的 prompt，覆盖 X trend、Reddit 讨论串、小红书 618/户外信号，以及体育、音乐、金融、时尚、健康和 AI web 话题。"
            },
            {
              en: "Source labels became part of the UX: not hard citations, but little honesty tags that say where the social weather report seems to be coming from.",
              zh: "source label 也变成了 UX 的一部分：它不是严格引用，而是一个小小的诚实标签，告诉用户这阵社交天气大概从哪里吹来。"
            }
          ]
        },
        {
          title: { en: "Today Scrubber", zh: "Today Scrubber" },
          lane: "MOD",
          items: [
            {
              en: "The old fixed dot indicator was replaced with CardPagerScrubber and DotScrubRail: long press, drag, scale the nearby dots, clamp to visible bounds, and jump directly to a chosen card.",
              zh: "旧的固定点状指示器被 CardPagerScrubber 和 DotScrubRail 替代：长按、拖动、附近圆点放大、可视范围内 clamp，并能直接跳到选中的卡。"
            },
            {
              en: "It is a tiny interaction with a big confession inside it: once content expands, navigation is no longer decoration. It is infrastructure.",
              zh: "这是个很小的交互，但藏着一个很大的坦白：内容一旦扩容，导航就不再是装饰，而是基础设施。"
            }
          ]
        }
      ],
      heuristics: [
        {
          text: {
            en: "Scale reveals interaction debt. A pager that felt cute for 12 cards becomes a tax when the catalog passes 200.",
            zh: "规模会暴露交互债。12 张卡时可爱的分页器，到了 200 张以上就会变成使用税。"
          },
          sources: ["Smalltalk/Views/TodayView.swift", "Smalltalk/Data/CardStore.swift"]
        },
        {
          text: {
            en: "Generated content needs a curated spine. The 12 base cards still define taste; the 200 generated cards fill the map around it.",
            zh: "生成内容需要一条策划脊柱。12 张 base card 仍然定义品味，200 张生成卡负责把地图铺开。"
          },
          sources: ["Smalltalk/Data/CardStore.swift"]
        },
        {
          text: {
            en: "Trending is strongest when it admits it is a social weather report, not a permanent encyclopedia.",
            zh: "Trending 最有用的时候，是承认自己像社交天气预报，而不是永恒百科全书。"
          },
          sources: ["Smalltalk/Data/TrendingStore.swift"]
        }
      ]
    },
    {
      id: "auth-branch-detour",
      date: "2026-05-20 -> 2026-05-21",
      badge: {
        en: "Branch Detour",
        zh: "分支岔路"
      },
      metric: {
        count: 29,
        label: {
          en: "auth stories",
          zh: "个 auth 故事"
        }
      },
      title: {
        en: "Auth proved it could exist, then stepped off main",
        zh: "Auth 证明自己能存在，然后退出 main"
      },
      summary: {
        en: "The archived auth PRD describes a full local-first identity system: models, provider abstraction, Keychain sessions, mock and SQLite providers, username/phone/Apple entry points, and user-scoped persistence. Git then tells the more dramatic second half: Apple sign-in wiring landed, and the next mainline commit removed the whole auth stack so the lightweight conversation app could breathe again.",
        zh: "归档 auth PRD 描述的是一套完整的本地优先身份系统：模型、provider 抽象、Keychain session、mock 与 SQLite provider、用户名/手机号/Apple 多入口，以及用户级持久化。git 则写下更戏剧化的后半段：Apple 登录链路刚接上，下一次 mainline 提交就把整套 auth 移出，让这个轻量对话应用重新喘口气。"
      },
      surfaces: [
        { en: "Auth", zh: "Auth" },
        { en: "App Entry", zh: "App 入口" },
        { en: "Saved", zh: "Saved" },
        { en: "Storage", zh: "存储" },
        { en: "Apple Sign In", zh: "Apple 登录" }
      ],
      sources: [
        { kind: "archived", path: "archive/2026-04-21-auth-system/prd.json" },
        { kind: "commit", path: "ab573a7 feat: wire apple sign in" },
        { kind: "commit", path: "240ab64 chore: remove auth from main" }
      ],
      storyGroups: [
        {
          title: { en: "What Was Added", zh: "曾经加上的东西" },
          lane: "ADD",
          items: [
            {
              en: "The auth branch covered the serious parts: AuthProvider, AuthStore, Keychain-backed SessionStore, mock sign-in, local SQLite storage, username and phone flows, reusable auth components, and Apple sign-in nonce handling.",
              zh: "auth 分支覆盖了很硬的部分：AuthProvider、AuthStore、Keychain-backed SessionStore、mock 登录、本地 SQLite 存储、用户名与手机号流程、复用 auth 组件，以及 Apple 登录 nonce 处理。"
            },
            {
              en: "By the end of the branch, this was no longer a sketch. It had enough plumbing to make the app feel like it was wearing a backpack full of keys.",
              zh: "到分支后期，它已经不是草图了，而是足够真实的管线。应用像是背上了一整包钥匙。"
            }
          ]
        },
        {
          title: { en: "What Was Removed", zh: "当前 main 移出的东西" },
          lane: "DEL",
          items: [
            {
              en: "Commit 240ab64 removed 2,336 lines across 27 files: the Auth directory, AuthStore, auth views, Apple sign-in view, auth model fields, entitlements, and the user-scoped Saved plumbing.",
              zh: "240ab64 在 27 个文件里移出 2,336 行：Auth 目录、AuthStore、登录视图、Apple 登录 view、auth model 字段、entitlements，以及 Saved 的用户级存储管线。"
            },
            {
              en: "The current main returns to an open app model: start the conversation experience first, postpone identity until it earns its place.",
              zh: "当前 main 回到开放应用模型：先让对话体验跑起来，身份系统等到真正需要它时再回来。"
            }
          ]
        },
        {
          title: { en: "Developer Read", zh: "开发者心理旁白" },
          lane: "READ",
          items: [
            {
              en: "This looks like the productive kind of overreach: build the hard version once, learn where the weight sits, then deliberately ship the lighter product.",
              zh: "这看起来像一种有价值的过度建设：先把困难版本做出来一次，摸清重量在哪里，再有意识地交付更轻的产品。"
            },
            {
              en: "There is a little sigh inside this rollback, but not defeat. More like: 'Good, now we know. Put the login machinery back on the shelf before it starts designing the whole app.'",
              zh: "这次回撤里有一点叹气，但不是失败。更像是：“很好，现在知道了。趁登录机器还没开始反过来设计整个 app，先把它放回架子上。”"
            }
          ]
        }
      ],
      heuristics: [
        {
          text: {
            en: "A removed branch can still be product progress when it turns uncertainty into an archived, build-proven path.",
            zh: "一个被移出的分支仍然可以是产品进展，只要它把不确定性变成了可归档、可验证的路径。"
          },
          sources: ["archive/2026-04-21-auth-system/prd.json", "240ab64 chore: remove auth from main"]
        },
        {
          text: {
            en: "Auth has gravity. Add it too early and the app starts orbiting accounts instead of the daily conversation habit.",
            zh: "Auth 有引力。太早加上它，应用就容易围绕账户旋转，而不是围绕每日对话习惯生长。"
          },
          sources: ["archive/2026-04-21-auth-system/prd.json"]
        },
        {
          text: {
            en: "Apple sign-in can be validated as wiring before it is validated as an account journey; simulator account state is not the same thing as product readiness.",
            zh: "Apple 登录可以先验证链路，再验证完整账户旅程；模拟器账号状态不等同于产品是否准备好。"
          },
          sources: ["ab573a7 feat: wire apple sign in"]
        }
      ]
    },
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
