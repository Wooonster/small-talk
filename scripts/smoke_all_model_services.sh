#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

if [[ -z "${UNISOUND_API_KEY:-}" && -z "${SMALLTALK_API_KEY:-}" ]]; then
  echo "missing UNISOUND_API_KEY or SMALLTALK_API_KEY" >&2
  exit 2
fi

echo "== U2 LLM =="
python3 scripts/smoke_unisound_llm.py

echo
echo "== U2-ASR realtime =="
python3 scripts/smoke_unisound_asr_realtime.py

echo
echo "== U2-TTS async =="
python3 scripts/smoke_unisound_tts_async.py
