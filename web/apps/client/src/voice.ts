type TranscriptHandler = (text: string) => void;
type FailureHandler = (error: Error) => void;

export class U2VoiceRecorder {
  private stream?: MediaStream;
  private context?: AudioContext;
  private worklet?: AudioWorkletNode;
  private socket?: WebSocket;
  private lastText = "";

  async start(contextPrompt: string, locale: "en" | "zh-CN", onTranscript: TranscriptHandler, onFailure: FailureHandler) {
    try {
      this.stream = await navigator.mediaDevices.getUserMedia({ audio: { channelCount: 1, echoCancellation: true, noiseSuppression: true } });
      this.context = new AudioContext();
      await this.context.audioWorklet.addModule("/pcm-worklet.js");
      const source = this.context.createMediaStreamSource(this.stream);
      this.worklet = new AudioWorkletNode(this.context, "smalltalk-pcm");
      const protocol = location.protocol === "https:" ? "wss:" : "ws:";
      this.socket = new WebSocket(`${protocol}//${location.host}/api/speech/asr?locale=${encodeURIComponent(locale)}`);
      this.socket.binaryType = "arraybuffer";
      await new Promise<void>((resolve, reject) => {
        const timeout = window.setTimeout(() => reject(new Error("Voice connection timed out")), 8_000);
        this.socket!.onopen = () => { window.clearTimeout(timeout); resolve(); };
        this.socket!.onerror = () => { window.clearTimeout(timeout); reject(new Error("Voice connection failed")); };
      });
      this.socket.send(JSON.stringify({ type: "start", context: contextPrompt.slice(0, 500), locale }));
      this.socket.onmessage = (event) => {
        const message = JSON.parse(String(event.data)) as { type: string; text?: string; message?: string };
        if (message.text) this.lastText = message.text;
        if (message.type === "complete" && message.text) onTranscript(message.text);
        if (message.type === "error") onFailure(new Error(message.message ?? "Voice recognition failed"));
      };
      this.worklet.port.onmessage = (event: MessageEvent<ArrayBuffer>) => {
        if (this.socket?.readyState === WebSocket.OPEN) this.socket.send(event.data);
      };
      source.connect(this.worklet);
      this.worklet.connect(this.context.destination);
    } catch (error) {
      await this.cancel();
      throw error;
    }
  }

  async stop(): Promise<string> {
    if (this.socket?.readyState === WebSocket.OPEN) this.socket.send(JSON.stringify({ type: "end" }));
    const transcript = await new Promise<string>((resolve, reject) => {
      const timeout = window.setTimeout(() => this.lastText ? resolve(this.lastText) : reject(new Error("No speech detected")), 9_000);
      if (!this.socket) { window.clearTimeout(timeout); reject(new Error("Voice is not connected")); return; }
      const socket = this.socket;
      const previous = socket.onmessage;
      this.socket.onmessage = (event) => {
        previous?.call(socket, event);
        const message = JSON.parse(String(event.data)) as { type: string; text?: string; message?: string };
        if (message.type === "complete") { window.clearTimeout(timeout); resolve(message.text ?? this.lastText); }
        if (message.type === "error") { window.clearTimeout(timeout); reject(new Error(message.message ?? "Voice recognition failed")); }
      };
    });
    await this.cancel();
    return transcript;
  }

  async cancel() {
    this.worklet?.disconnect();
    this.socket?.close();
    this.stream?.getTracks().forEach((track) => track.stop());
    await this.context?.close().catch(() => undefined);
    this.worklet = undefined; this.socket = undefined; this.stream = undefined; this.context = undefined;
  }
}

export type BrowserRecognition = {
  lang: string; interimResults: boolean; continuous: boolean;
  onresult: ((event: { results: ArrayLike<{ 0: { transcript: string }; isFinal: boolean }> }) => void) | null;
  onerror: ((event: { error: string }) => void) | null;
  onend: (() => void) | null;
  start(): void; stop(): void; abort(): void;
};

type SpeechRecognitionConstructor = new () => BrowserRecognition;

export function browserSpeechRecognition() {
  return (window as typeof window & { SpeechRecognition?: SpeechRecognitionConstructor; webkitSpeechRecognition?: SpeechRecognitionConstructor })
    .SpeechRecognition ?? (window as typeof window & { webkitSpeechRecognition?: SpeechRecognitionConstructor }).webkitSpeechRecognition;
}
