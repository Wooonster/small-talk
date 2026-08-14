import type { Capabilities, Locale, PracticeReplyRequest, Tone } from "@smalltalk/contracts";

export class ApiError extends Error {
  constructor(message: string, readonly retryable = false) { super(message); }
}

async function request<T>(path: string, init?: RequestInit): Promise<T> {
  const response = await fetch(path, init);
  if (!response.ok) {
    const body = await response.json().catch(() => null) as { error?: { message?: string; retryable?: boolean } } | null;
    throw new ApiError(body?.error?.message ?? `Request failed (${response.status})`, body?.error?.retryable ?? response.status >= 500);
  }
  return response.json() as Promise<T>;
}

export async function getCapabilities(): Promise<Capabilities> {
  return request<Capabilities>("/api/capabilities");
}

export async function startPractice(cardId: string, tone: Tone, locale: Locale) {
  return request<{ reply: { text: string; feedbackHint: string }; provider: "model" | "mock" }>("/api/practice/opening", {
    method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify({ cardId, tone, locale }),
  });
}

export async function replyToPractice(payload: PracticeReplyRequest) {
  return request<{ reply: { text: string; feedbackHint: string }; provider: "model" | "mock" }>("/api/practice/reply", {
    method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify(payload),
  });
}

export async function speakText(text: string, locale: Locale) {
  try {
    const response = await fetch("/api/speech/tts", {
      method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify({ text, locale }),
    });
    if (!response.ok) throw new Error("tts unavailable");
    const audio = new Audio(URL.createObjectURL(await response.blob()));
    await audio.play();
    return;
  } catch {
    if (!("speechSynthesis" in window)) throw new ApiError("Speech playback is unavailable");
    await new Promise<void>((resolve, reject) => {
      const utterance = new SpeechSynthesisUtterance(text);
      utterance.lang = "en-US";
      utterance.rate = 0.94;
      utterance.onend = () => resolve();
      utterance.onerror = () => reject(new ApiError("Speech playback is unavailable"));
      speechSynthesis.cancel();
      speechSynthesis.speak(utterance);
    });
  }
}

