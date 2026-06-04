#!/usr/bin/env python3
import argparse
import json
import os
import sys
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path


def env(name, default=None):
    value = os.environ.get(name)
    if value is None or not value.strip():
        return default
    return value.strip()


def check_base_resp(decoded, context):
    base_resp = decoded.get("base_resp") or {}
    status_code = int(base_resp.get("status_code", 0) or 0)
    if status_code != 0:
        message = base_resp.get("status_msg") or base_resp.get("status_message") or "unknown error"
        raise RuntimeError(f"{context} failed with status {status_code}: {message}")


def open_json(request, timeout):
    try:
        with urllib.request.urlopen(request, timeout=timeout) as response:
            body = response.read().decode("utf-8")
    except urllib.error.HTTPError as exc:
        body = exc.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"HTTP {exc.code}: {body}") from exc
    return json.loads(body)


def main():
    parser = argparse.ArgumentParser(description="Smoke test Unisound U2-TTS async synthesis")
    parser.add_argument("--text", default="Hello, this is a Smalltalk U2 TTS smoke test.")
    parser.add_argument("--output", help="Path to write the downloaded audio. Defaults to a temp mp3.")
    parser.add_argument("--timeout", type=int, default=30)
    parser.add_argument("--poll-interval", type=float, default=1.0)
    args = parser.parse_args()

    api_key = env("UNISOUND_API_KEY") or env("SMALLTALK_API_KEY")
    if not api_key:
        print("missing UNISOUND_API_KEY or SMALLTALK_API_KEY", file=sys.stderr)
        return 2

    base_url = env("SMALLTALK_TTS_BASE_URL", env("UNISOUND_TTS_BASE_URL", "https://maas-api.hivoice.cn/v1")).rstrip("/")
    model = env("SMALLTALK_TTS_MODEL", env("UNISOUND_TTS_MODEL", "u2-tts"))
    voice_id = env("SMALLTALK_TTS_VOICE_ID", env("UNISOUND_TTS_VOICE_ID", "cn_male_chenyu"))
    sample_rate = int(env("SMALLTALK_TTS_SAMPLE_RATE", env("UNISOUND_TTS_SAMPLE_RATE", "24000")))
    audio_format = env("SMALLTALK_TTS_AUDIO_FORMAT", env("UNISOUND_TTS_AUDIO_FORMAT", "mp3"))
    trace_id = f"smalltalk-smoke-tts-{int(time.time())}"

    create_payload = {
        "model": model,
        "text": args.text,
        "voice_setting": {
            "voice_id": voice_id,
            "speed": int(env("SMALLTALK_TTS_SPEED", env("UNISOUND_TTS_SPEED", "50"))),
            "volume": int(env("SMALLTALK_TTS_VOLUME", env("UNISOUND_TTS_VOLUME", "50"))),
            "pitch": int(env("SMALLTALK_TTS_PITCH", env("UNISOUND_TTS_PITCH", "50"))),
            "bright": int(env("SMALLTALK_TTS_BRIGHT", env("UNISOUND_TTS_BRIGHT", "50"))),
        },
        "audio_setting": {
            "audio_sample_rate": sample_rate,
            "format": audio_format,
            "channel": 1,
        },
    }
    emotion = env("SMALLTALK_TTS_EMOTION", env("UNISOUND_TTS_EMOTION"))
    if emotion:
        create_payload["voice_setting"]["emotion"] = emotion

    create_request = urllib.request.Request(
        f"{base_url}/audio/speech/tasks",
        data=json.dumps(create_payload, ensure_ascii=False).encode("utf-8"),
        method="POST",
        headers={
            "Authorization": f"Bearer {api_key}",
            "Content-Type": "application/json",
            "Trace-Id": trace_id,
        },
    )

    try:
        created = open_json(create_request, timeout=15)
        check_base_resp(created, "create")
        task_id = str(created.get("task_id") or "").strip()
        if not task_id:
            raise RuntimeError(f"create response did not include task_id: {created}")

        deadline = time.time() + args.timeout
        file_id = ""
        last_status = None
        while time.time() < deadline:
            query = urllib.parse.urlencode({"task_id": task_id})
            query_request = urllib.request.Request(
                f"{base_url}/audio/speech/tasks?{query}",
                method="GET",
                headers={
                    "Authorization": f"Bearer {api_key}",
                    "Trace-Id": trace_id,
                },
            )
            queried = open_json(query_request, timeout=15)
            check_base_resp(queried, "query")
            last_status = str(queried.get("status") or "").strip()
            if last_status.lower() == "success":
                file_id = str(queried.get("file_id") or "").strip()
                break
            if last_status.lower() == "failed":
                raise RuntimeError(f"TTS task failed: {queried}")
            time.sleep(max(0.2, args.poll_interval))

        if not file_id:
            raise TimeoutError(f"TTS task {task_id} timed out while status={last_status}")

        download_query = urllib.parse.urlencode({"file_id": file_id})
        download_request = urllib.request.Request(
            f"{base_url}/files/retrieve_content?{download_query}",
            method="GET",
            headers={
                "Authorization": f"Bearer {api_key}",
                "Trace-Id": trace_id,
            },
        )
        try:
            with urllib.request.urlopen(download_request, timeout=30) as response:
                audio = response.read()
        except urllib.error.HTTPError as exc:
            body = exc.read().decode("utf-8", errors="replace")
            raise RuntimeError(f"download HTTP {exc.code}: {body}") from exc

        if not audio:
            raise RuntimeError("downloaded audio is empty")

        if args.output:
            output_path = Path(args.output)
        else:
            fd, temp_path = tempfile.mkstemp(prefix="smalltalk-u2-tts-", suffix=f".{audio_format}")
            os.close(fd)
            output_path = Path(temp_path)
        output_path.write_bytes(audio)
        print(json.dumps(
            {
                "ok": True,
                "model": model,
                "voice_id": voice_id,
                "task_id": task_id,
                "file_id": file_id,
                "audio_bytes": len(audio),
                "output": str(output_path),
            },
            ensure_ascii=False,
            indent=2,
        ))
        return 0
    except Exception as exc:
        print(json.dumps({"ok": False, "error": str(exc)}, ensure_ascii=False, indent=2), file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
