#!/usr/bin/env python3
import json
import os
import sys
import time
import urllib.error
import urllib.request


def env(name, default=None):
    value = os.environ.get(name)
    if value is None or not value.strip():
        return default
    return value.strip()


def parse_json_object(text):
    cleaned = text.replace("```json", "").replace("```", "").strip()
    try:
        return json.loads(cleaned), True
    except json.JSONDecodeError:
        pass

    start = cleaned.find("{")
    end = cleaned.rfind("}")
    if start >= 0 and end >= start:
        try:
            return json.loads(cleaned[start : end + 1]), True
        except json.JSONDecodeError:
            pass

    return {
        "reply": cleaned,
        "feedbackHint": "Service connected, but the model did not return strict JSON.",
    }, False


def main():
    api_key = env("UNISOUND_API_KEY") or env("SMALLTALK_API_KEY")
    if not api_key:
        print("missing UNISOUND_API_KEY or SMALLTALK_API_KEY", file=sys.stderr)
        return 2

    base_url = env("SMALLTALK_LLM_BASE_URL", env("UNISOUND_BASE_URL", "https://maas-api.hivoice.cn/v1"))
    model = env("SMALLTALK_LLM_MODEL", env("UNISOUND_LLM_MODEL", "u2"))
    endpoint = base_url.rstrip("/") + "/chat/completions"

    payload = {
        "model": model,
        "messages": [
            {
                "role": "system",
                "content": (
                    "You are the Smalltalk app scene partner. Return strict JSON only: "
                    '{"reply":"...","feedbackHint":"..."}. Do not analyze or use markdown.'
                ),
            },
            {
                "role": "user",
                "content": "Cafe scene. The learner says: Nice to meet you. Continue naturally.",
            },
        ],
        "max_tokens": 600,
        "temperature": 0.6,
        "top_p": 0.88,
        "stream": False,
    }

    request = urllib.request.Request(
        endpoint,
        data=json.dumps(payload).encode("utf-8"),
        method="POST",
        headers={
            "Authorization": f"Bearer {api_key}",
            "Content-Type": "application/json",
            "Trace-Id": f"smalltalk-smoke-llm-{int(time.time())}",
        },
    )

    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            body = response.read().decode("utf-8")
    except urllib.error.HTTPError as exc:
        body = exc.read().decode("utf-8", errors="replace")
        print(f"HTTP {exc.code}: {body}", file=sys.stderr)
        return 1

    decoded = json.loads(body)
    choice = decoded.get("choices", [{}])[0]
    content = choice.get("message", {}).get("content", "").strip()
    if not content:
        message = choice.get("message", {})
        print(json.dumps(
            {
                "ok": False,
                "reason": "empty content",
                "model": decoded.get("model", model),
                "finish_reason": choice.get("finish_reason"),
                "has_reasoning_content": bool(message.get("reasoning_content")),
                "usage": decoded.get("usage", {}),
            },
            ensure_ascii=False,
            indent=2,
        ), file=sys.stderr)
        return 1

    parsed, strict_json = parse_json_object(content)
    reply = str(parsed.get("reply", "")).strip()
    if not reply:
        print(f"missing reply in model content: {content}", file=sys.stderr)
        return 1

    usage = decoded.get("usage", {})
    print(json.dumps(
        {
            "ok": True,
            "model": decoded.get("model", model),
            "reply": reply,
            "feedbackHint": parsed.get("feedbackHint"),
            "strict_json": strict_json,
            "usage": usage,
        },
        ensure_ascii=False,
        indent=2,
    ))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
