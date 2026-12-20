"""Minimal OpenAI Responses API client (stdlib only) with timeouts and retries.

POST {base_url}/responses with {model, instructions, input, max_output_tokens}.
Text is read from output[] items of type "message" → content[] of type
"output_text" (the docs warn not to assume output[0].content[0]).
"""

from __future__ import annotations

import json
import random
import time
import urllib.error
import urllib.request
from dataclasses import dataclass
from typing import Any, Callable

from ogk.ai.budget import Usage
from ogk.ai.config import AIConfig

RETRY_STATUS = {408, 409, 429, 500, 502, 503, 504}
BACKOFF_BASE_S = 1.0
BACKOFF_CAP_S = 20.0

Transport = Callable[[str, dict[str, str], bytes, float], tuple[int, bytes]]


class AIRequestError(Exception):
    pass


@dataclass
class AIResult:
    text: str
    usage: Usage
    model: str
    response_id: str


def urllib_transport(url: str, headers: dict[str, str], body: bytes, timeout: float) -> tuple[int, bytes]:
    request = urllib.request.Request(url, data=body, headers=headers, method="POST")
    try:
        with urllib.request.urlopen(request, timeout=timeout) as response:
            return response.status, response.read()
    except urllib.error.HTTPError as exc:
        return exc.code, exc.read()


class ResponsesClient:
    def __init__(self, config: AIConfig, api_key: str, transport: Transport = urllib_transport,
                 sleep: Callable[[float], None] = time.sleep) -> None:
        self._config = config
        self._key = api_key
        self._transport = transport
        self._sleep = sleep

    def create(self, instructions: str, prompt: str) -> AIResult:
        payload = {
            "model": self._config.model,
            "instructions": instructions,
            "input": prompt,
            "max_output_tokens": self._config.max_output_tokens,
        }
        body = json.dumps(payload).encode("utf-8")
        headers = {"Authorization": f"Bearer {self._key}", "Content-Type": "application/json"}
        url = self._config.base_url.rstrip("/") + "/responses"
        for attempt in range(self._config.max_retries + 1):
            try:
                status, raw = self._transport(url, headers, body, self._config.timeout_s)
            except (urllib.error.URLError, TimeoutError, OSError) as exc:
                status, raw = 0, str(exc).encode()
            if status == 200:
                return parse_response(json.loads(raw))
            if (status not in RETRY_STATUS and status != 0) or attempt == self._config.max_retries:
                raise AIRequestError(f"OpenAI API error {status}: {_error_message(raw)}")
            self._sleep(min(BACKOFF_CAP_S, BACKOFF_BASE_S * 2 ** attempt) * random.uniform(0.5, 1.0))
        raise AIRequestError("unreachable")


def parse_response(data: dict[str, Any]) -> AIResult:
    texts = [
        part.get("text", "")
        for item in data.get("output", []) if item.get("type") == "message"
        for part in item.get("content", []) if part.get("type") == "output_text"
    ]
    if data.get("status") == "incomplete" and not texts:
        reason = (data.get("incomplete_details") or {}).get("reason", "unknown")
        raise AIRequestError(f"response incomplete ({reason}); try raising max_output_tokens")
    return AIResult("\n".join(texts).strip(), Usage.from_response(data.get("usage") or {}), data.get("model", ""), data.get("id", ""))


def _error_message(raw: bytes) -> str:
    try:
        return json.loads(raw).get("error", {}).get("message", raw[:300].decode(errors="replace"))
    except (json.JSONDecodeError, AttributeError):
        return raw[:300].decode(errors="replace")
