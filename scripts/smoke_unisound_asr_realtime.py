#!/usr/bin/env python3
import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time
import uuid
import wave
from pathlib import Path

try:
    import websocket
except ImportError:  # pragma: no cover - developer machine dependency check
    websocket = None


def env(name, default=None):
    value = os.environ.get(name)
    if value is None or not value.strip():
        return default
    return value.strip()


def make_temp_wav(text, keep_audio=False):
    if not shutil.which("say") or not shutil.which("afconvert"):
        raise RuntimeError("macOS say and afconvert are required when --wav/--pcm is not provided")

    temp_dir = Path(tempfile.mkdtemp(prefix="smalltalk-asr-smoke-"))
    aiff_path = temp_dir / "speech.aiff"
    wav_path = temp_dir / "speech-16k.wav"
    subprocess.run(["say", "-v", "Samantha", "-o", str(aiff_path), text], check=True)
    subprocess.run(["afconvert", "-f", "WAVE", "-d", "LEI16@16000", str(aiff_path), str(wav_path)], check=True)
    return wav_path, None if keep_audio else temp_dir


def wav_to_pcm(path):
    path = Path(path)
    with wave.open(str(path), "rb") as wav:
        channels = wav.getnchannels()
        sample_width = wav.getsampwidth()
        frame_rate = wav.getframerate()
        frames = wav.readframes(wav.getnframes())

    if channels == 1 and sample_width == 2 and frame_rate == 16000:
        return frames

    if not shutil.which("afconvert"):
        raise RuntimeError(f"{path} must be 16 kHz mono 16-bit PCM WAV, or afconvert must be installed")

    with tempfile.TemporaryDirectory(prefix="smalltalk-asr-convert-") as temp_dir:
        converted = Path(temp_dir) / "converted.wav"
        subprocess.run(["afconvert", "-f", "WAVE", "-d", "LEI16@16000", str(path), str(converted)], check=True)
        return wav_to_pcm(converted)


def load_pcm(args):
    if args.pcm:
        return Path(args.pcm).read_bytes(), None
    if args.wav:
        return wav_to_pcm(args.wav), None

    wav_path, cleanup_dir = make_temp_wav(args.text, keep_audio=args.keep_audio)
    if args.keep_audio:
        print(f"kept generated audio at {wav_path}", file=sys.stderr)
    return wav_to_pcm(wav_path), cleanup_dir


def recv_until_end(ws, timeout_seconds):
    deadline = time.time() + timeout_seconds
    fixed_segments = []
    variable = ""
    messages = []

    while time.time() < deadline:
        ws.settimeout(max(0.1, deadline - time.time()))
        raw = ws.recv()
        if isinstance(raw, bytes):
            raw = raw.decode("utf-8", errors="replace")
        message = json.loads(raw)
        messages.append(message)

        code = int(message.get("code", 0))
        if code != 0:
            raise RuntimeError(f"ASR server error {code}: {message.get('msg', '')}")

        text = str(message.get("text") or "").strip()
        kind = message.get("type")
        if kind == "fixed" and text:
            if not fixed_segments or fixed_segments[-1] != text:
                fixed_segments.append(text)
            variable = ""
        elif kind == "variable" and text:
            variable = text

        if message.get("end") is True:
            transcript = " ".join(fixed_segments).strip() or variable.strip()
            return transcript, messages

    raise TimeoutError("ASR realtime session did not send end=true before timeout")


def main():
    parser = argparse.ArgumentParser(description="Smoke test Unisound U2-ASR realtime WebSocket")
    parser.add_argument("--text", default="hello this is a smalltalk realtime speech smoke test")
    parser.add_argument("--wav", help="Path to WAV audio; converted to 16 kHz mono PCM if needed")
    parser.add_argument("--pcm", help="Path to raw 16 kHz mono signed little-endian PCM")
    parser.add_argument("--context", default="Smalltalk English practice app")
    parser.add_argument("--keep-audio", action="store_true")
    parser.add_argument("--chunk-bytes", type=int, default=3200, help="Default is 100 ms at 16 kHz 16-bit mono")
    parser.add_argument("--timeout", type=int, default=25)
    args = parser.parse_args()

    if websocket is None:
        print("missing Python package websocket-client; install it or run in the Codex workspace runtime", file=sys.stderr)
        return 2

    api_key = env("UNISOUND_API_KEY") or env("SMALLTALK_API_KEY")
    if not api_key:
        print("missing UNISOUND_API_KEY or SMALLTALK_API_KEY", file=sys.stderr)
        return 2

    base_url = env("SMALLTALK_ASR_WS_URL", env("UNISOUND_ASR_WS_URL", "wss://maas-api.hivoice.cn/v1/audio/asr/realtime"))
    model = env("SMALLTALK_ASR_MODEL", env("UNISOUND_ASR_MODEL", "u2-asr"))
    trace_id = "smalltalk" + uuid.uuid4().hex
    separator = "&" if "?" in base_url else "?"
    url = f"{base_url}{separator}model={model}&trace_id={trace_id}"

    cleanup_dir = None
    try:
        pcm, cleanup_dir = load_pcm(args)
        ws = websocket.create_connection(
            url,
            header=[f"Authorization: Bearer {api_key}"],
            timeout=10,
        )
        start = {
            "type": "start",
            "data": {
                "format": "pcm",
                "sample": "16k",
                "variable": "true",
                "punctuation": "true",
                "post_proc": "true",
                "max_start_silence": "1500",
                "max_end_silence": "650",
                "context": args.context[:500],
                "speaker_separate": "false",
            },
        }
        ws.send(json.dumps(start, ensure_ascii=False))

        chunk_size = max(640, args.chunk_bytes)
        for offset in range(0, len(pcm), chunk_size):
            chunk = pcm[offset : offset + chunk_size]
            ws.send_binary(chunk)
            time.sleep(min(0.08, len(chunk) / 32000.0))

        ws.send(json.dumps({"type": "end"}))
        transcript, messages = recv_until_end(ws, args.timeout)
        ws.close()

        if not transcript:
            print(json.dumps({"ok": False, "trace_id": trace_id, "messages": messages[-3:]}, ensure_ascii=False, indent=2))
            return 1

        print(json.dumps(
            {
                "ok": True,
                "trace_id": trace_id,
                "transcript": transcript,
                "message_count": len(messages),
                "last_message": messages[-1] if messages else None,
            },
            ensure_ascii=False,
            indent=2,
        ))
        return 0
    finally:
        if cleanup_dir is not None:
            shutil.rmtree(cleanup_dir, ignore_errors=True)


if __name__ == "__main__":
    raise SystemExit(main())
