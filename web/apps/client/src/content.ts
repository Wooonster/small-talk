import type { Locale, LocalizedText, SceneId, Tone, TopicCard } from "@smalltalk/contracts";
import { cardsContentSchema, trendingContentSchema } from "@smalltalk/contracts";
import cardsJson from "../../../../shared/content/cards.json";
import trendingJson from "../../../../shared/content/trending.json";

export const cardsContent = cardsContentSchema.parse(cardsJson);
export const trendingContent = trendingContentSchema.parse(trendingJson);
export const cards = cardsContent.cards;
export const scenes = cardsContent.scenes;
export const tones = cardsContent.tones;

export function localize(value: LocalizedText, locale: Locale): string {
  return locale === "zh-CN" ? value.zhCN : value.en;
}

export function cardVariant(card: TopicCard, tone: Tone) {
  return card.toneVariants.find((variant) => variant.tone === tone) ?? card.toneVariants[0]!;
}

export function cardForToday(date = new Date()): TopicCard {
  const start = new Date(date.getFullYear(), 0, 0);
  const day = Math.floor((date.getTime() - start.getTime()) / 86_400_000);
  return cards[(Math.max(1, day) - 1) % cards.length]!;
}

export function sceneFor(id: string) {
  return scenes.find((scene) => scene.id === id);
}

export function sceneCards(id: string) {
  return cards.filter((card) => card.scene === id);
}

const practiceOpenings: Record<SceneId, string> = {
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

export function practiceOpeningForScene(scene: SceneId) {
  return practiceOpenings[scene];
}
