"""AI settings: model choice, budgets and pricing. API keys come from the environment only."""

from __future__ import annotations

import json
import os
import re
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

CONFIG_PATH = Path(".ogk") / "ai.json"
API_KEY_ENV = "OPENAI_API_KEY"
KEY_LIKE_RE = re.compile(r"sk-[A-Za-z0-9_\-]{16,}")

# Model IDs and prices from the official docs, checked 2026-12-20:
#   https://developers.openai.com/api/docs/guides/latest-model
#   https://developers.openai.com/api/docs/guides/reasoning (lower-cost options)
#   https://developers.openai.com/api/docs/pricing (Standard tier, short context)
# Prices change; override them in .ogk/ai.json rather than trusting these forever.
PRICING_SOURCE = "https://developers.openai.com/api/docs/pricing (checked 2026-12-20)"
DEFAULT_PRICING: dict[str, dict[str, float]] = {
    "gpt-6.3-astra": {"input": 8.00, "cached_input": 0.40, "output": 40.00},
    "gpt-6.1-terra": {"input": 1.00, "cached_input": 0.05, "output": 5.00},
    "gpt-6-luna": {"input": 0.10, "cached_input": 0.01, "output": 0.50},
}
# Budget-friendly default for a project aimed at developers with little money to spare.
DEFAULT_MODEL = "gpt-6.1-terra"


class AIConfigError(Exception):
    pass


@dataclass
class AIConfig:
    model: str = DEFAULT_MODEL
    max_output_tokens: int = 4000
    monthly_budget_usd: float = 5.00
    per_request_max_usd: float = 0.50
    base_url: str = "https://api.openai.com/v1"
    timeout_s: float = 90.0
    max_retries: int = 3
    max_context_chars: int = 60000
    pricing: dict[str, dict[str, float]] = field(default_factory=lambda: dict(DEFAULT_PRICING))

    def price(self) -> dict[str, float]:
        if self.model not in self.pricing:
            raise AIConfigError(
                f"no pricing for model '{self.model}'. Add it under \"pricing\" in {CONFIG_PATH} "
                f"(USD per 1M tokens: input, cached_input, output) so spending limits can be enforced."
            )
        return self.pricing[self.model]


def load_config(project_root: Path, overrides: dict[str, Any] | None = None) -> AIConfig:
    path = project_root / CONFIG_PATH
    raw: dict[str, Any] = {}
    if path.is_file():
        text = path.read_text(encoding="utf-8")
        if KEY_LIKE_RE.search(text) or "api_key" in text:
            raise AIConfigError(f"{path} looks like it contains an API key. Remove it and use ${API_KEY_ENV} instead.")
        raw = json.loads(text)
    raw.update({k: v for k, v in (overrides or {}).items() if v is not None})
    config = AIConfig()
    pricing = dict(DEFAULT_PRICING)
    pricing.update(raw.pop("pricing", {}))
    config.pricing = pricing
    for key, value in raw.items():
        if not hasattr(config, key):
            raise AIConfigError(f"unknown AI setting '{key}' in {path}")
        setattr(config, key, value)
    if config.max_output_tokens < 16:
        raise AIConfigError("max_output_tokens must be at least 16 (API minimum)")
    return config


def api_key() -> str:
    key = os.environ.get(API_KEY_ENV, "").strip()
    if not key:
        raise AIConfigError(f"${API_KEY_ENV} is not set. AI features are optional; everything else works without it.")
    return key
