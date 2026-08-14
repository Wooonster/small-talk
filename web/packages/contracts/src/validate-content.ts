import { readFile } from "node:fs/promises";
import path from "node:path";
import { cardsContentSchema, trendingContentSchema } from "./index.js";

const root = path.resolve(process.cwd(), "../../../shared/content");
const [cardsRaw, trendingRaw] = await Promise.all([
  readFile(path.join(root, "cards.json"), "utf8"),
  readFile(path.join(root, "trending.json"), "utf8"),
]);
const cards = cardsContentSchema.parse(JSON.parse(cardsRaw));
const trending = trendingContentSchema.parse(JSON.parse(trendingRaw));
console.log(`Validated ${cards.cards.length} cards, ${cards.scenes.length} scenes, and ${trending.topics.length} trending topics.`);

