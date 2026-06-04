# Smalltalk model smoke tests

These scripts exercise the same provider contracts used by the app. They do not
store secrets; pass keys through the shell environment.

## U2 LLM

Run both model smoke tests:

```sh
UNISOUND_API_KEY=... scripts/smoke_all_model_services.sh
```

Or test each service separately.

```sh
UNISOUND_API_KEY=... python3 scripts/smoke_unisound_llm.py
```

Useful overrides:

```sh
SMALLTALK_LLM_BASE_URL=https://maas-api.hivoice.cn/v1 \
SMALLTALK_LLM_MODEL=u2 \
UNISOUND_API_KEY=... \
python3 scripts/smoke_unisound_llm.py
```

## U2-ASR realtime

```sh
UNISOUND_API_KEY=... python3 scripts/smoke_unisound_asr_realtime.py
```

By default the script uses macOS `say` and `afconvert` to create a temporary
16 kHz mono PCM WAV, then streams raw PCM frames through the realtime WebSocket.
You can also pass your own audio:

```sh
UNISOUND_API_KEY=... python3 scripts/smoke_unisound_asr_realtime.py --wav /path/to/16k-mono.wav
UNISOUND_API_KEY=... python3 scripts/smoke_unisound_asr_realtime.py --pcm /path/to/16k-mono.s16le
```

## U2-TTS async

```sh
UNISOUND_API_KEY=... python3 scripts/smoke_unisound_tts_async.py
```

Useful overrides:

```sh
SMALLTALK_TTS_MODEL=u2-tts \
SMALLTALK_TTS_VOICE_ID=cn_male_chenyu \
SMALLTALK_TTS_SAMPLE_RATE=24000 \
UNISOUND_API_KEY=... \
python3 scripts/smoke_unisound_tts_async.py --text "A short Smalltalk reply."
```

The script creates an async TTS task, polls for `Success`, downloads the returned
audio file, and prints the local mp3 path.
