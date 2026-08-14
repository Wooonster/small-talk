import { z } from "zod";

export const localeSchema = z.enum(["en", "zh-CN"]);
export const toneSchema = z.enum(["natural", "humorous", "polite", "breezy"]);
export const sceneSchema = z.enum([
  "office", "cafe", "party", "firstMeet", "dating", "travel", "commute", "gym",
  "neighborhood", "family", "classroom", "conference", "online", "gaming", "shopping",
  "wellness", "sports", "music", "pets", "weekend",
]);
export const localizedTextSchema = z.object({ en: z.string().min(1), zhCN: z.string().min(1) });
export const practiceLineSchema = z.object({ text: z.string().min(1), translation: z.string().min(1) });

export const sceneContentSchema = z.object({
  id: sceneSchema,
  title: localizedTextSchema,
  subtitle: localizedTextSchema,
  routeCode: z.string().min(2),
  icon: z.string().min(1),
});

export const toneContentSchema = z.object({ id: toneSchema, label: localizedTextSchema });

export const topicCardSchema = z.object({
  id: z.string().min(1),
  title: localizedTextSchema,
  hookLine: localizedTextSchema,
  scene: sceneSchema,
  toneVariants: z.array(z.object({
    tone: toneSchema,
    opener: practiceLineSchema,
    followUp: practiceLineSchema,
  })).length(4),
  dialogues: z.array(z.object({
    speaker: z.enum(["you", "them"]),
    text: z.string().min(1),
    translation: z.string().min(1),
    intentLabel: localizedTextSchema,
  })).min(1),
  rescuePrompts: z.array(z.object({
    id: z.string().min(1),
    situation: localizedTextSchema,
    suggestedReply: practiceLineSchema,
  })).min(1),
  difficulty: z.enum(["easy", "medium"]),
  languageMode: z.literal("bilingual"),
});

export const cardsContentSchema = z.object({
  version: z.literal(1),
  scenes: z.array(sceneContentSchema).length(20),
  tones: z.array(toneContentSchema).length(4),
  cards: z.array(topicCardSchema).min(1),
}).superRefine((value, context) => {
  const ids = new Set<string>();
  value.cards.forEach((card, cardIndex) => {
    if (ids.has(card.id)) context.addIssue({ code: "custom", path: ["cards", cardIndex, "id"], message: `Duplicate card id: ${card.id}` });
    ids.add(card.id);
    const tones = new Set(card.toneVariants.map((variant) => variant.tone));
    if (tones.size !== 4) context.addIssue({ code: "custom", path: ["cards", cardIndex, "toneVariants"], message: "Every tone must appear exactly once" });
  });
});

export const trendingContentSchema = z.object({
  version: z.literal(1),
  tags: z.array(z.object({ id: z.string().min(1), label: localizedTextSchema })).min(1),
  topics: z.array(z.object({
    id: z.string().min(1),
    headline: localizedTextSchema,
    teaser: localizedTextSchema,
    tags: z.array(z.string().min(1)).min(1),
    sourceLabel: z.string().min(1),
    ageDays: z.number().int().min(0),
    suggestedOpener: practiceLineSchema,
  })).min(1),
}).superRefine((value, context) => {
  const ids = new Set<string>();
  const tags = new Set(value.tags.map((tag) => tag.id));
  value.topics.forEach((topic, index) => {
    if (ids.has(topic.id)) context.addIssue({ code: "custom", path: ["topics", index, "id"], message: `Duplicate topic id: ${topic.id}` });
    ids.add(topic.id);
    topic.tags.forEach((tag) => {
      if (!tags.has(tag)) context.addIssue({ code: "custom", path: ["topics", index, "tags"], message: `Unknown tag: ${tag}` });
    });
  });
});

export const practiceMessageSchema = z.object({ role: z.enum(["assistant", "user"]), text: z.string().trim().min(1).max(2_000) });
export const practiceOpeningRequestSchema = z.object({ cardId: z.string().min(1), tone: toneSchema, locale: localeSchema });
export const practiceReplyRequestSchema = practiceOpeningRequestSchema.extend({ history: z.array(practiceMessageSchema).min(1).max(10) });
export const practiceReplySchema = z.object({ reply: z.object({ text: z.string().min(1), feedbackHint: z.string().min(1) }), provider: z.enum(["model", "mock"]) });
export const ttsRequestSchema = z.object({ text: z.string().trim().min(1).max(800), locale: localeSchema.optional().default("en") });
export const capabilitiesSchema = z.object({ practice: z.enum(["model", "mock"]), asr: z.enum(["u2", "browser"]), tts: z.enum(["u2", "browser"]) });
export const apiErrorSchema = z.object({ error: z.object({ code: z.string(), message: z.string(), retryable: z.boolean() }) });

export type Locale = z.infer<typeof localeSchema>;
export type Tone = z.infer<typeof toneSchema>;
export type SceneId = z.infer<typeof sceneSchema>;
export type LocalizedText = z.infer<typeof localizedTextSchema>;
export type PracticeLine = z.infer<typeof practiceLineSchema>;
export type SceneContent = z.infer<typeof sceneContentSchema>;
export type TopicCard = z.infer<typeof topicCardSchema>;
export type CardsContent = z.infer<typeof cardsContentSchema>;
export type TrendingContent = z.infer<typeof trendingContentSchema>;
export type PracticeOpeningRequest = z.infer<typeof practiceOpeningRequestSchema>;
export type PracticeReplyRequest = z.infer<typeof practiceReplyRequestSchema>;
export type PracticeReply = z.infer<typeof practiceReplySchema>;
export type Capabilities = z.infer<typeof capabilitiesSchema>;

