import type { Locale, PracticeReplyRequest, Tone, TopicCard } from "@smalltalk/contracts";
import { config } from "./config.js";

type ModelPayload = { reply: string; feedbackHint: string };
type PracticeResult = ModelPayload & { provider: "model" | "mock" };

const temperature: Record<Tone, number> = { natural: .7, humorous: .82, polite: .62, breezy: .76 };

function systemPrompt(card: TopicCard, tone: Tone, locale: Locale) {
  const variant = card.toneVariants.find((item) => item.tone === tone) ?? card.toneVariants[0]!;
  const examples = card.dialogues.slice(0, 4).map((turn) => `${turn.speaker === "you" ? "Learner" : "Partner"}: ${turn.text}`).join("\n");
  const feedbackLanguage = locale === "zh-CN" ? "Simplified Chinese" : "English";
  return `You are the conversation partner inside Smalltalk, an English practice app.
Scene: ${card.scene} / ${card.title.en}
Situation: ${card.hookLine.en}
Tone: ${tone}
Learner's target opener: ${variant.opener.text}
Useful follow-up: ${variant.followUp.text}

Stay inside the role-play. Reply as the other person, not as a tutor.
The reply field must always be natural spoken English in one or two short sentences.
Leave room for the learner to answer. Ask a gentle follow-up when useful.
Do not correct grammar inline. Put one tiny coaching note in feedbackHint.
feedbackHint must be under 18 words and written in ${feedbackLanguage}.
Do not reason step by step, use markdown, or include code fences.
Return strict JSON only: {"reply":"...","feedbackHint":"..."}

Example flavor:
${examples}`;
}

export function parseModelPayload(content: string): ModelPayload {
  const cleaned = content.replaceAll("```json", "").replaceAll("```", "").trim();
  const candidates = [cleaned, cleaned.slice(cleaned.indexOf("{"), cleaned.lastIndexOf("}") + 1)].filter(Boolean);
  for (const candidate of candidates) {
    try {
      const payload = JSON.parse(candidate) as Partial<ModelPayload>;
      if (payload.reply?.trim()) return { reply: payload.reply.trim(), feedbackHint: payload.feedbackHint?.trim() || "Good turn. Keep it short and easy to answer." };
    } catch { /* try the next candidate */ }
  }
  return { reply: cleaned || "Tell me a little more about that.", feedbackHint: "Good turn. Keep it short and easy to answer." };
}

async function complete(messages: { role: "system" | "user" | "assistant"; content: string }[], tone: Tone) {
  const endpoint = config.chatBaseUrl.replace(/\/$/, "").endsWith("chat/completions") ? config.chatBaseUrl : `${config.chatBaseUrl.replace(/\/$/, "")}/chat/completions`;
  const controller = new AbortController(); const timeout = setTimeout(() => controller.abort(), config.chatTimeoutMs);
  try {
    const response = await fetch(endpoint, {
      method: "POST",
      signal: controller.signal,
      headers: { authorization: `Bearer ${config.apiKey}`, "content-type": "application/json" },
      body: JSON.stringify({ model: config.chatModel, messages, stream: false, max_tokens: 600, temperature: temperature[tone], top_p: .88 }),
    });
    if (!response.ok) throw new Error(`Model returned HTTP ${response.status}`);
    const body = await response.json() as { choices?: { message?: { content?: string } }[] };
    const content = body.choices?.[0]?.message?.content?.trim();
    if (!content) throw new Error("Model returned an empty response");
    return parseModelPayload(content);
  } finally { clearTimeout(timeout); }
}

export async function opening(card: TopicCard, tone: Tone, locale: Locale): Promise<PracticeResult> {
  if (!config.apiKey) return { ...mockOpening(card, locale), provider: "mock" };
  try {
    return { ...await complete([{ role: "system", content: systemPrompt(card, tone, locale) }, { role: "user", content: "Start the role-play as the other person. Give me a short opening line in strict JSON." }], tone), provider: "model" };
  } catch { return { ...mockOpening(card, locale), provider: "mock" }; }
}

export async function reply(card: TopicCard, payload: PracticeReplyRequest): Promise<PracticeResult> {
  if (!config.apiKey) return { ...mockReply(payload.history.at(-1)?.text ?? "", payload.history.length, payload.locale), provider: "mock" };
  try {
    return { ...await complete([{ role: "system", content: systemPrompt(card, payload.tone, payload.locale) }, ...payload.history.map((item) => ({ role: item.role, content: item.text }))], payload.tone), provider: "model" };
  } catch { return { ...mockReply(payload.history.at(-1)?.text ?? "", payload.history.length, payload.locale), provider: "mock" }; }
}

function mockOpening(card: TopicCard, locale: Locale): ModelPayload {
  const sceneOpenings: Record<TopicCard["scene"], string> = {
    office: "Hey—morning. How's your day going?",
    cafe: "Hey, is anyone sitting here?",
    party: "Hey, I don't think we've met yet.",
    firstMeet: "Hi, I'm Alex. Nice to meet you.",
    dating: "Hey, I'm glad we made it. How's your evening going?",
    travel: "Long day of traveling, huh?",
    commute: "Looks like we caught the busy one today.",
    gym: "Hey—are you using this bench?",
    neighborhood: "Hey, I think I've seen you around.",
    family: "Hey, it's good to see you.",
    classroom: "Hey, did you catch what the assignment was?",
    conference: "Hi—what brought you to this session?",
    online: "Hey, glad you made it into the chat.",
    gaming: "Hey, ready for another round?",
    shopping: "There are way too many options here.",
    wellness: "Hey, how's your day feeling so far?",
    sports: "That was quite a game, wasn't it?",
    music: "This is a great crowd tonight.",
    pets: "Your pet looks like they have a lot of personality.",
    weekend: "Hey, how's your weekend going?",
  };
  return {
    reply: sceneOpenings[card.scene],
    feedbackHint: locale === "zh-CN" ? "先说一句简短、自然、容易接住的话。" : "Start with one short, natural line that is easy to answer.",
  };
}

function mockReply(input: string, turn: number, locale: Locale): ModelPayload {
  const replies = ["That makes sense. What made you notice it today?", "I get that. Is that usually how you feel about it?", "That's interesting—tell me one more thing about it."];
  return {
    reply: input.includes("?") ? replies[turn % replies.length]! : "I can see that. What would make it even better?",
    feedbackHint: locale === "zh-CN" ? "很好。再加一个轻松的问题，让对方更容易继续。" : "Nice. Add one soft question so the other person has room to continue.",
  };
}
