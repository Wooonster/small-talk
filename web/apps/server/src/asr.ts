import type { FastifyRequest } from "fastify";
import WebSocket, { type RawData } from "ws";
import { config } from "./config.js";

type ClientSocket = { readyState: number; send(data: string | Buffer): void; close(code?: number, reason?: string): void; on(event: "message", listener: (data: RawData, isBinary: boolean) => void): void; on(event: "close" | "error", listener: () => void): void };

const MAX_AUDIO_BYTES = 6_000_000;
const MAX_PENDING_BYTES = 512_000;

function bufferFrom(data: RawData): Buffer {
  if (Array.isArray(data)) return Buffer.concat(data);
  if (data instanceof ArrayBuffer) return Buffer.from(data);
  return Buffer.from(data.buffer, data.byteOffset, data.byteLength);
}

export function handleAsr(client: ClientSocket, request: FastifyRequest) {
  let locale = new URL(request.url, "http://smalltalk.local").searchParams.get("locale") === "zh-CN" ? "zh-CN" : "en";
  const copy = (en: string, zhCN: string) => locale === "zh-CN" ? zhCN : en;
  if (!config.apiKey) { client.send(JSON.stringify({ type: "error", code: "ASR_UNAVAILABLE", message: copy("Cloud speech recognition is not configured.", "云端语音识别尚未配置。") })); client.close(1013, "ASR unavailable"); return; }
  const origin = request.headers.origin;
  if (origin && !config.allowedOrigins.has(origin)) {
    const hostOrigin = `${request.protocol}://${request.headers.host}`;
    if (origin !== hostOrigin) { client.close(1008, "Origin not allowed"); return; }
  }

  let upstream: WebSocket | undefined; let totalBytes = 0; let pendingBytes = 0; let ended = false; let variable = ""; const fixed: string[] = []; const pending: Buffer[] = [];
  const traceId = crypto.randomUUID().replaceAll("-", "");
  const timer = setTimeout(() => closeAll(1000, "Session timed out"), 90_000);
  const sendClient = (value: unknown) => { if (client.readyState === WebSocket.OPEN) client.send(JSON.stringify(value)); };
  const bestText = () => fixed.length ? fixed.join(" ").trim() : variable.trim();

  function closeAll(code = 1000, reason = "Complete") {
    clearTimeout(timer); upstream?.close(code, reason); if (client.readyState === WebSocket.OPEN) client.close(code, reason);
  }

  client.on("message", (data, isBinary) => {
    if (isBinary) {
      if (!upstream || ended) return;
      const chunk = bufferFrom(data);
      totalBytes += chunk.byteLength;
      if (totalBytes > MAX_AUDIO_BYTES) { sendClient({ type: "error", code: "AUDIO_TOO_LARGE", message: copy("The recording is too long.", "录音时间过长，请缩短后重试。") }); closeAll(1009, "Audio too large"); return; }
      if (upstream.readyState === WebSocket.OPEN) upstream.send(chunk);
      else if (upstream.readyState === WebSocket.CONNECTING && pendingBytes + chunk.byteLength <= MAX_PENDING_BYTES) { pending.push(chunk); pendingBytes += chunk.byteLength; }
      return;
    }
    let message: { type?: string; context?: string; locale?: string };
    try { message = JSON.parse(data.toString()); } catch { sendClient({ type: "error", code: "INVALID_FRAME", message: copy("Invalid speech frame.", "语音数据格式无效。") }); return; }
    if (message.type === "start" && !upstream) {
      locale = message.locale === "zh-CN" ? "zh-CN" : "en";
      const url = new URL(config.asrUrl); url.searchParams.set("model", config.asrModel); url.searchParams.set("trace_id", traceId);
      upstream = new WebSocket(url, { headers: { authorization: `Bearer ${config.apiKey}` }, handshakeTimeout: 12_000 });
      upstream.on("open", () => {
        upstream?.send(JSON.stringify({ type: "start", data: { format: "pcm", sample: "16k", variable: "true", punctuation: "true", post_proc: "true", max_end_silence: String(Math.min(2_000, Math.max(200, config.asrEndSilenceMs))), context: message.context?.slice(0, 500) || undefined, speaker_separate: "false" } }));
        for (const chunk of pending.splice(0)) upstream?.send(chunk);
        pendingBytes = 0;
        if (ended) upstream?.send(JSON.stringify({ type: "end" }));
      });
      upstream.on("message", (payload) => {
        try {
          const result = JSON.parse(payload.toString()) as { code?: number; msg?: string; type?: string; text?: string; end?: boolean };
          if (result.code && result.code !== 0) { sendClient({ type: "error", code: `UPSTREAM_${result.code}`, message: result.msg ?? copy("Speech recognition failed.", "语音识别失败，请重试。") }); closeAll(1011, "Upstream error"); return; }
          const text = result.text?.trim() ?? "";
          if (result.type === "fixed" && text && fixed.at(-1) !== text) { fixed.push(text); variable = ""; }
          if (result.type === "variable" && text) variable = text;
          const normalized = bestText();
          sendClient({ type: result.end ? "complete" : result.type === "fixed" ? "fixed" : "variable", text: normalized, traceId });
          if (result.end) closeAll();
        } catch { sendClient({ type: "error", code: "INVALID_UPSTREAM", message: copy("Speech recognition returned an invalid response.", "语音识别服务返回了无效结果。") }); }
      });
      upstream.on("error", () => { sendClient({ type: "error", code: "ASR_CONNECTION", message: copy("Speech recognition could not connect.", "无法连接语音识别服务。") }); closeAll(1011, "ASR connection failed"); });
      upstream.on("close", () => { if (!ended && bestText()) sendClient({ type: "complete", text: bestText(), traceId }); });
    } else if (message.type === "end" && upstream) { ended = true; if (upstream.readyState === WebSocket.OPEN) upstream.send(JSON.stringify({ type: "end" })); }
  });
  client.on("close", () => closeAll()); client.on("error", () => closeAll(1011, "Client error"));
}
