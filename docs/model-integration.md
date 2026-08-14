# Smalltalk model integration

Smalltalk keeps model traffic behind small provider interfaces so U2 can be
swapped later without touching the Practice UI.

The Web edition adds a server boundary: browsers never receive provider keys and communicate only with same-origin Fastify REST/WebSocket routes.

## Architecture

```mermaid
flowchart LR
  PracticeView["PracticeView"] --> VoiceCoordinator["VoicePracticeCoordinator"]
  PracticeView --> AppStore["AppStore"]
  VoiceCoordinator --> SpeechProvider["PracticeSpeechProvider"]
  AppStore --> PracticeProvider["PracticeProvider"]

  SpeechProvider --> LocalASR["Argmax/Apple speech"]
  SpeechProvider --> CloudASR["RealtimeSpeechRecognizer"]
  CloudASR --> U2ASR["U2-ASR WebSocket"]
  SpeechProvider --> CloudTTS["UnisoundAsyncTTSClient"]
  CloudTTS --> U2TTS["U2-TTS async task"]

  PracticeProvider --> ChatClient["ChatModelClient"]
  ChatClient --> U2LLM["OpenAI-compatible U2 LLM"]
```

The intended boundary is:

- `PracticeProvider`: conversation logic, prompts, chat model calls, feedback.
- `PracticeSpeechProvider`: microphone, ASR, speech playback, cancellation.
- `RealtimeSpeechRecognizer`: realtime ASR protocol abstraction.
- `UnisoundAsyncTTSClient`: async TTS create/query/download protocol abstraction.
- `ChatModelClient`: OpenAI-compatible chat protocol abstraction.

For Web, the equivalent boundary is:

```mermaid
flowchart LR
  WebPractice["React Practice"] --> Fastify["Fastify same-origin API"]
  WebMic["AudioWorklet · 16 kHz PCM"] --> ASRWS["/api/speech/asr"]
  Fastify --> U2LLM["U2 LLM"]
  ASRWS --> U2ASR["U2 realtime ASR"]
  Fastify --> U2TTS["U2 async TTS"]
  WebPractice -. fallback .-> BrowserSpeech["SpeechRecognition / speechSynthesis"]
```

## Default behavior

`ModelServiceConfiguration.current()` resolves configuration from:

1. Environment variables.
2. Launch arguments such as `-SmalltalkAPIKey value` or `--SmalltalkAPIKey=value`.
3. `UserDefaults` keys.
4. Built-in defaults.

If an API key exists, `automatic` mode uses U2 for chat, realtime ASR, and
U2-TTS. If U2-TTS fails at runtime, playback falls back to Apple Voice. If no key
exists, the app remains usable with the mock Practice provider and the available
local/system speech provider.

## Configuration keys

| Purpose | Environment | Launch/UserDefaults | Default |
| --- | --- | --- | --- |
| API key | `UNISOUND_API_KEY`, `SMALLTALK_API_KEY` | `SmalltalkAPIKey`, `UnisoundAPIKey` | none |
| Practice provider | `SMALLTALK_PRACTICE_PROVIDER`, `SMALLTALK_LLM_PROVIDER` | `SmalltalkPracticeProvider`, `SmalltalkLLMProvider` | `automatic` |
| Speech provider | `SMALLTALK_SPEECH_PROVIDER`, `SMALLTALK_ASR_PROVIDER` | `SmalltalkSpeechProvider`, `SmalltalkASRProvider` | `automatic` |
| Chat base URL | `SMALLTALK_LLM_BASE_URL`, `UNISOUND_BASE_URL` | `SmalltalkLLMBaseURL`, `UnisoundBaseURL` | `https://maas-api.hivoice.cn/v1` |
| Chat model | `SMALLTALK_LLM_MODEL`, `UNISOUND_LLM_MODEL` | `SmalltalkLLMModel`, `UnisoundLLMModel` | `u2` |
| ASR WebSocket URL | `SMALLTALK_ASR_WS_URL`, `UNISOUND_ASR_WS_URL` | `SmalltalkASRWebSocketURL`, `UnisoundASRWebSocketURL` | `wss://maas-api.hivoice.cn/v1/audio/asr/realtime` |
| ASR model | `SMALLTALK_ASR_MODEL`, `UNISOUND_ASR_MODEL` | `SmalltalkASRModel`, `UnisoundASRModel` | `u2-asr` |
| ASR end silence | `SMALLTALK_ASR_MAX_END_SILENCE_MS` | `SmalltalkASRMaxEndSilenceMS` | `650` |
| ASR hotwords | `SMALLTALK_ASR_HOTWORDS` | `SmalltalkASRHotwords` | none |
| TTS provider | `SMALLTALK_TTS_PROVIDER`, `UNISOUND_TTS_PROVIDER` | `SmalltalkTTSProvider`, `UnisoundTTSProvider` | `automatic` |
| TTS base URL | `SMALLTALK_TTS_BASE_URL`, `UNISOUND_TTS_BASE_URL` | `SmalltalkTTSBaseURL`, `UnisoundTTSBaseURL` | `https://maas-api.hivoice.cn/v1` |
| TTS model | `SMALLTALK_TTS_MODEL`, `UNISOUND_TTS_MODEL` | `SmalltalkTTSModel`, `UnisoundTTSModel` | `u2-tts` |
| TTS voice | `SMALLTALK_TTS_VOICE_ID`, `UNISOUND_TTS_VOICE_ID` | `SmalltalkTTSVoiceID`, `UnisoundTTSVoiceID` | `cn_male_chenyu` |
| TTS speed | `SMALLTALK_TTS_SPEED`, `UNISOUND_TTS_SPEED` | `SmalltalkTTSSpeed`, `UnisoundTTSSpeed` | `50` |
| TTS volume | `SMALLTALK_TTS_VOLUME`, `UNISOUND_TTS_VOLUME` | `SmalltalkTTSVolume`, `UnisoundTTSVolume` | `50` |
| TTS pitch | `SMALLTALK_TTS_PITCH`, `UNISOUND_TTS_PITCH` | `SmalltalkTTSPitch`, `UnisoundTTSPitch` | `50` |
| TTS bright | `SMALLTALK_TTS_BRIGHT`, `UNISOUND_TTS_BRIGHT` | `SmalltalkTTSBright`, `UnisoundTTSBright` | `50` |
| TTS emotion | `SMALLTALK_TTS_EMOTION`, `UNISOUND_TTS_EMOTION` | `SmalltalkTTSEmotion`, `UnisoundTTSEmotion` | none |
| TTS sample rate | `SMALLTALK_TTS_SAMPLE_RATE`, `UNISOUND_TTS_SAMPLE_RATE` | `SmalltalkTTSSampleRate`, `UnisoundTTSSampleRate` | `24000` |
| TTS audio format | `SMALLTALK_TTS_AUDIO_FORMAT`, `UNISOUND_TTS_AUDIO_FORMAT` | `SmalltalkTTSAudioFormat`, `UnisoundTTSAudioFormat` | `mp3` |
| TTS timeout | `SMALLTALK_TTS_TIMEOUT_SECONDS`, `UNISOUND_TTS_TIMEOUT_SECONDS` | `SmalltalkTTSTimeoutSeconds`, `UnisoundTTSTimeoutSeconds` | `24` |

Provider values:

- Practice: `automatic`, `mock`, `openai-compatible`, `unisound`.
- Speech: `automatic`, `system`, `on-device`, `unisound`.
- TTS: `automatic`, `system`, `unisound`.

## Web provider configuration

Copy `web/.env.example` to `web/.env`. The Web server accepts the same primary U2 settings, with timeouts and WebSocket origins kept server-side. `GET /api/capabilities` reports whether each capability is backed by U2 or a browser/local fallback.

Practice prompts always require an English partner reply. `locale=en` requests English coaching; `locale=zh-CN` requests Simplified Chinese coaching and localized API errors. ASR is always configured for English practice audio and TTS always reads the English reply.

The ASR browser path sends a start JSON frame, 16 kHz mono PCM binary frames, and an end JSON frame. Sessions are origin-checked, capped at 6 MB and 90 seconds, and are not logged. TTS uses create/query/download polling with an abort timeout. Text input remains available when both speech paths fail.

```sh
cd web
cp .env.example .env
pnpm dev
curl http://localhost:8787/api/capabilities
```

## Local smoke tests

Run without storing secrets:

```sh
UNISOUND_API_KEY=... scripts/smoke_all_model_services.sh
```

Or run the parts independently:

```sh
UNISOUND_API_KEY=... python3 scripts/smoke_unisound_llm.py
UNISOUND_API_KEY=... python3 scripts/smoke_unisound_asr_realtime.py
UNISOUND_API_KEY=... python3 scripts/smoke_unisound_tts_async.py
```

The ASR smoke script generates a temporary macOS voice sample with `say`, converts
it to 16 kHz mono PCM WAV with `afconvert`, and streams raw PCM frames over the
same realtime WebSocket protocol used in the app.

## Real-device experiment checklist

1. Add a temporary Xcode scheme launch argument:

   ```text
   -SmalltalkAPIKey <key>
   -SmalltalkPracticeProvider unisound
   -SmalltalkSpeechProvider unisound
   -SmalltalkTTSProvider unisound
   ```

2. Install to iPhone and open Practice.
3. Confirm the voice badge says `U2 Voice`.
4. Tap mic, say a short sentence, stop.
5. Expected flow: `Listening -> Transcribing -> Sending -> Partner speaking`.
6. Capture the first-turn timing:
   - tap-to-listening
   - stop-to-transcript
   - transcript-to-LLM reply
   - reply-to-speech-start

## Supplier swap notes

To add another LLM vendor:

1. Implement `ChatModelClient`.
2. Add a backend case or map config to that client in `PracticeProviderFactory`.
3. Keep `PracticePromptBuilder` vendor-neutral unless the new provider requires a
   protocol-specific output format.

To add another realtime ASR vendor:

1. Implement `RealtimeSpeechRecognizer`.
2. Reuse `UnisoundPracticeSpeechProvider`'s audio capture shape or extract a
   shared cloud speech provider if the second vendor also accepts 16 kHz PCM.
3. Keep TTS separate; U2-TTS is an async create/query/download client with Apple
   Voice fallback for low-latency resilience.
