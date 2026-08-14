import { existsSync } from "node:fs";
import path from "node:path";
import Fastify from "fastify";
import helmet from "@fastify/helmet";
import rateLimit from "@fastify/rate-limit";
import fastifyStatic from "@fastify/static";
import websocket from "@fastify/websocket";
import { capabilitiesSchema, localeSchema, practiceOpeningRequestSchema, practiceReplyRequestSchema, ttsRequestSchema } from "@smalltalk/contracts";
import { ZodError } from "zod";
import { config } from "./config.js";
import { cardsById } from "./content.js";
import { handleAsr } from "./asr.js";
import { opening, reply as practiceReply } from "./practice.js";
import { synthesize } from "./tts.js";

const app = Fastify({ logger: { redact: ["req.headers.authorization", "request.body.history", "request.body.text"] }, bodyLimit: 64 * 1024, trustProxy: true });

await app.register(helmet, { contentSecurityPolicy: { directives: { defaultSrc: ["'self'"], scriptSrc: ["'self'"], styleSrc: ["'self'", "'unsafe-inline'"], imgSrc: ["'self'", "data:", "blob:"], fontSrc: ["'self'", "data:"], connectSrc: ["'self'", "ws:", "wss:"], mediaSrc: ["'self'", "blob:"] } } });
await app.register(rateLimit, { global: false });
await app.register(websocket, { options: { maxPayload: 256 * 1024 } });

const localizedError = (locale: "en" | "zh-CN", code: string, retryable: boolean, en: string, zh: string) => ({ error: { code, message: locale === "zh-CN" ? zh : en, retryable } });

app.get("/api/health", { config: { rateLimit: { max: 120, timeWindow: "1 minute" } } }, async () => ({ status: "ok", version: 1 }));
app.get("/api/capabilities", { config: { rateLimit: { max: 60, timeWindow: "1 minute" } } }, async () => capabilitiesSchema.parse({ practice: config.apiKey ? "model" : "mock", asr: config.apiKey ? "u2" : "browser", tts: config.apiKey ? "u2" : "browser" }));

app.post("/api/practice/opening", { config: { rateLimit: { max: 30, timeWindow: "1 minute" } } }, async (request, response) => {
  const payload = practiceOpeningRequestSchema.parse(request.body);
  const card = cardsById.get(payload.cardId);
  if (!card) return response.code(404).send(localizedError(payload.locale, "CARD_NOT_FOUND", false, "That conversation card no longer exists.", "这张对话卡片已不存在。"));
  const result = await opening(card, payload.tone, payload.locale);
  return { reply: { text: result.reply, feedbackHint: result.feedbackHint }, provider: result.provider };
});

app.post("/api/practice/reply", { config: { rateLimit: { max: 45, timeWindow: "1 minute" } } }, async (request, response) => {
  const payload = practiceReplyRequestSchema.parse(request.body);
  const card = cardsById.get(payload.cardId);
  if (!card) return response.code(404).send(localizedError(payload.locale, "CARD_NOT_FOUND", false, "That conversation card no longer exists.", "这张对话卡片已不存在。"));
  const result = await practiceReply(card, payload);
  return { reply: { text: result.reply, feedbackHint: result.feedbackHint }, provider: result.provider };
});

app.post("/api/speech/tts", { config: { rateLimit: { max: 24, timeWindow: "1 minute" } } }, async (request, response) => {
  const payload = ttsRequestSchema.parse(request.body);
  if (!config.apiKey) return response.code(503).send(localizedError(payload.locale, "TTS_UNAVAILABLE", true, "Cloud speech is not configured. Browser speech will be used.", "云端语音尚未配置，将改用浏览器朗读。"));
  try {
    const audio = await synthesize(payload.text);
    return response.type(audio.contentType).header("cache-control", "no-store").send(Buffer.from(audio.bytes));
  } catch {
    return response.code(502).send(localizedError(payload.locale, "TTS_FAILED", true, "Speech playback is temporarily unavailable.", "语音播放暂时不可用。"));
  }
});

app.get("/api/speech/asr", { websocket: true, config: { rateLimit: { max: 12, timeWindow: "1 minute" } } }, (socket, request) => handleAsr(socket, request));

app.setErrorHandler((error, request, response) => {
  if (error instanceof ZodError) {
    const locale = localeSchema.safeParse((request.body as { locale?: unknown } | undefined)?.locale).success ? (request.body as { locale: "en" | "zh-CN" }).locale : "en";
    return response.code(400).send(localizedError(locale, "INVALID_REQUEST", false, "Some request details are invalid. Please check and try again.", "请求内容不完整，请检查后重试。"));
  }
  const requestedLocale = localeSchema.safeParse((request.body as { locale?: unknown } | undefined)?.locale);
  const locale = requestedLocale.success ? requestedLocale.data : "en";
  if ((error as { statusCode?: number }).statusCode === 429) {
    return response.code(429).send(localizedError(locale, "RATE_LIMITED", true, "Too many requests. Please wait a moment and try again.", "请求过于频繁，请稍后再试。"));
  }
  if ((error as { statusCode?: number }).statusCode === 413) {
    return response.code(413).send(localizedError(locale, "PAYLOAD_TOO_LARGE", false, "The request is too large.", "请求内容过大。"));
  }
  request.log.error({ err: error }, "request failed");
  return response.code(500).send(localizedError(locale, "INTERNAL_ERROR", true, "Something went wrong on our end. Please try again.", "服务暂时出现问题，请稍后重试。"));
});

if (existsSync(config.clientDist)) {
  await app.register(fastifyStatic, { root: path.resolve(config.clientDist), prefix: "/", wildcard: false });
  app.setNotFoundHandler((request, response) => {
    if (request.url.startsWith("/api/")) return response.code(404).send({ error: { code: "NOT_FOUND", message: "API route not found.", retryable: false } });
    return response.type("text/html").sendFile("index.html");
  });
}

await app.listen({ host: config.host, port: config.port });
