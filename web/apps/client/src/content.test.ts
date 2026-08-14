import { describe, expect, it } from "vitest";
import { cardForToday, cards, localize, practiceOpeningForScene, scenes, tones } from "./content";

describe("shared content in the web client", () => {
  it("preserves the migrated content inventory", () => {
    expect(cards).toHaveLength(212);
    expect(scenes).toHaveLength(20);
    expect(tones.map((tone) => tone.id)).toEqual(["natural", "humorous", "polite", "breezy"]);
  });

  it("uses the same one-based day-of-year rotation as iOS", () => {
    expect(cardForToday(new Date(2026, 0, 1)).id).toBe(cards[0]!.id);
    expect(cardForToday(new Date(2026, 0, 2)).id).toBe(cards[1]!.id);
  });

  it("localizes auxiliary copy while keeping explicit locale boundaries", () => {
    const text = { en: "Office", zhCN: "办公室" };
    expect(localize(text, "en")).toBe("Office");
    expect(localize(text, "zh-CN")).toBe("办公室");
  });

  it("starts every local practice scene with English partner dialogue", () => {
    for (const scene of scenes) expect(practiceOpeningForScene(scene.id)).toMatch(/[A-Za-z]/);
  });
});
