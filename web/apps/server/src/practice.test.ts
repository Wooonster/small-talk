import { describe, expect, it } from "vitest";
import { parseModelPayload } from "./practice.js";

describe("practice model payload", () => {
  it("parses strict JSON", () => expect(parseModelPayload('{"reply":"Nice to meet you.","feedbackHint":"Keep it warm."}')).toEqual({ reply: "Nice to meet you.", feedbackHint: "Keep it warm." }));
  it("extracts JSON from fences", () => expect(parseModelPayload('```json\n{"reply":"That sounds good.","feedbackHint":"Ask one question."}\n```').reply).toBe("That sounds good."));
  it("falls back to plain text", () => expect(parseModelPayload("Tell me more.").reply).toBe("Tell me more."));
});
