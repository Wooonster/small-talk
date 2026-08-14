const number = (value: string | undefined, fallback: number) => {
  const parsed = Number(value); return Number.isFinite(parsed) ? parsed : fallback;
};

export const config = {
  host: process.env.HOST ?? "0.0.0.0",
  port: number(process.env.PORT, 8787),
  apiKey: process.env.UNISOUND_API_KEY ?? process.env.SMALLTALK_API_KEY ?? "",
  chatBaseUrl: process.env.SMALLTALK_LLM_BASE_URL ?? process.env.UNISOUND_BASE_URL ?? "https://maas-api.hivoice.cn/v1",
  chatModel: process.env.SMALLTALK_LLM_MODEL ?? process.env.UNISOUND_LLM_MODEL ?? "u2",
  chatTimeoutMs: number(process.env.SMALLTALK_LLM_TIMEOUT_SECONDS, 28) * 1_000,
  asrUrl: process.env.SMALLTALK_ASR_WS_URL ?? process.env.UNISOUND_ASR_WS_URL ?? "wss://maas-api.hivoice.cn/v1/audio/asr/realtime",
  asrModel: process.env.SMALLTALK_ASR_MODEL ?? process.env.UNISOUND_ASR_MODEL ?? "u2-asr",
  asrEndSilenceMs: number(process.env.SMALLTALK_ASR_MAX_END_SILENCE_MS, 650),
  ttsBaseUrl: process.env.SMALLTALK_TTS_BASE_URL ?? process.env.UNISOUND_BASE_URL ?? "https://maas-api.hivoice.cn/v1",
  ttsModel: process.env.SMALLTALK_TTS_MODEL ?? process.env.UNISOUND_TTS_MODEL ?? "u2-tts",
  ttsVoiceId: process.env.SMALLTALK_TTS_VOICE_ID ?? process.env.UNISOUND_TTS_VOICE_ID ?? "cn_male_chenyu",
  ttsSpeed: number(process.env.SMALLTALK_TTS_SPEED, 50),
  ttsVolume: number(process.env.SMALLTALK_TTS_VOLUME, 50),
  ttsPitch: number(process.env.SMALLTALK_TTS_PITCH, 50),
  ttsBright: number(process.env.SMALLTALK_TTS_BRIGHT, 50),
  ttsEmotion: process.env.SMALLTALK_TTS_EMOTION || undefined,
  ttsSampleRate: number(process.env.SMALLTALK_TTS_SAMPLE_RATE, 24_000),
  ttsFormat: process.env.SMALLTALK_TTS_AUDIO_FORMAT ?? "mp3",
  ttsTimeoutMs: number(process.env.SMALLTALK_TTS_TIMEOUT_SECONDS, 24) * 1_000,
  contentRoot: process.env.SMALLTALK_CONTENT_ROOT ?? new URL("../../../../shared/content/", import.meta.url).pathname,
  clientDist: process.env.SMALLTALK_CLIENT_DIST ?? new URL("../../client/dist/", import.meta.url).pathname,
  allowedOrigins: new Set((process.env.SMALLTALK_ALLOWED_ORIGINS ?? "http://localhost:5173,http://127.0.0.1:5173").split(",").map((value) => value.trim()).filter(Boolean)),
};
