import { describe, expect, it } from "vitest";
import { cardsContentSchema, trendingContentSchema } from "./index.js";

describe("content schemas", () => {
  it("rejects missing Chinese localization", () => {
    expect(() => cardsContentSchema.parse({ version: 1, scenes: [], tones: [], cards: [] })).toThrow();
  });

  it("rejects unknown trending tags", () => {
    expect(() => trendingContentSchema.parse({
      version: 1,
      tags: [{ id: "Known", label: { en: "Known", zhCN: "已知" } }],
      topics: [{
        id: "topic", headline: { en: "Title", zhCN: "标题" }, teaser: { en: "Text", zhCN: "正文" },
        tags: ["Unknown"], sourceLabel: "Source", ageDays: 0,
        suggestedOpener: { text: "What do you think?", translation: "你怎么看？" },
      }],
    })).toThrow(/Unknown tag/);
  });
});
