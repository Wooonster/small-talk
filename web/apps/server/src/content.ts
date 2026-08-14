import { readFileSync } from "node:fs";
import path from "node:path";
import { cardsContentSchema, trendingContentSchema } from "@smalltalk/contracts";
import { config } from "./config.js";

export const cardsContent = cardsContentSchema.parse(JSON.parse(readFileSync(path.join(config.contentRoot, "cards.json"), "utf8")));
export const trendingContent = trendingContentSchema.parse(JSON.parse(readFileSync(path.join(config.contentRoot, "trending.json"), "utf8")));
export const cardsById = new Map(cardsContent.cards.map((card) => [card.id, card]));

