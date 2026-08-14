import { config } from "./config.js";

const sleep = (milliseconds: number) => new Promise((resolve) => setTimeout(resolve, milliseconds));
const endpoint = (suffix: string) => `${config.ttsBaseUrl.replace(/\/$/, "")}/${suffix.replace(/^\//, "")}`;
const headers = () => ({ authorization: `Bearer ${config.apiKey}`, "trace-id": crypto.randomUUID() });

export async function synthesize(text: string): Promise<{ bytes: ArrayBuffer; contentType: string }> {
  if (!config.apiKey) throw new Error("TTS is not configured");
  const controller = new AbortController(); const timeout = setTimeout(() => controller.abort(), config.ttsTimeoutMs);
  try {
    const create = await fetch(endpoint("audio/speech/tasks"), {
      method: "POST", signal: controller.signal,
      headers: { ...headers(), "content-type": "application/json;charset=UTF-8" },
      body: JSON.stringify({ model: config.ttsModel, text, voice_setting: { voice_id: config.ttsVoiceId, speed: config.ttsSpeed, volume: config.ttsVolume, pitch: config.ttsPitch, bright: config.ttsBright, ...(config.ttsEmotion ? { emotion: config.ttsEmotion } : {}) }, audio_setting: { audio_sample_rate: config.ttsSampleRate, format: config.ttsFormat, channel: 1 } }),
    });
    if (!create.ok) throw new Error(`TTS create returned HTTP ${create.status}`);
    const created = await create.json() as { task_id?: string; base_resp?: { status_code?: number; status_msg?: string } };
    if (created.base_resp?.status_code && created.base_resp.status_code !== 0) throw new Error(created.base_resp.status_msg ?? "TTS create failed");
    if (!created.task_id) throw new Error("TTS returned no task id");
    const deadline = Date.now() + config.ttsTimeoutMs;
    let fileId: number | undefined;
    while (Date.now() < deadline) {
      const query = await fetch(`${endpoint("audio/speech/tasks")}?task_id=${encodeURIComponent(created.task_id)}`, { headers: headers(), signal: controller.signal });
      if (!query.ok) throw new Error(`TTS query returned HTTP ${query.status}`);
      const body = await query.json() as { status?: string; file_id?: number; base_resp?: { status_code?: number; status_msg?: string } };
      if (body.base_resp?.status_code && body.base_resp.status_code !== 0) throw new Error(body.base_resp.status_msg ?? "TTS query failed");
      if (body.status?.toLowerCase() === "success") { fileId = body.file_id; break; }
      if (body.status?.toLowerCase() === "failed") throw new Error(body.base_resp?.status_msg ?? "TTS task failed");
      await sleep(750);
    }
    if (fileId === undefined) throw new Error("TTS timed out");
    const audio = await fetch(`${endpoint("files/retrieve_content")}?file_id=${fileId}`, { headers: headers(), signal: controller.signal });
    if (!audio.ok) throw new Error(`TTS download returned HTTP ${audio.status}`);
    return { bytes: await audio.arrayBuffer(), contentType: audio.headers.get("content-type") ?? `audio/${config.ttsFormat}` };
  } finally { clearTimeout(timeout); }
}

