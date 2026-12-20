"""Token usage ledger, cost estimation and spending limits."""

from __future__ import annotations

import json
import time
from dataclasses import dataclass
from pathlib import Path
from typing import Any

from ogk.ai.config import AIConfig

LEDGER_PATH = Path(".ogk") / "ai_usage.jsonl"
CHARS_PER_TOKEN = 4  # rough heuristic; real usage comes back from the API
TOKENS_PER_MILLION = 1_000_000


class BudgetExceeded(Exception):
    pass


@dataclass(frozen=True)
class Usage:
    input_tokens: int
    cached_tokens: int
    output_tokens: int

    @classmethod
    def from_response(cls, usage: dict[str, Any]) -> Usage:
        details = usage.get("input_tokens_details") or {}
        return cls(int(usage.get("input_tokens", 0)), int(details.get("cached_tokens", 0)), int(usage.get("output_tokens", 0)))


def estimate_tokens(text: str) -> int:
    return max(1, len(text) // CHARS_PER_TOKEN)


def cost_usd(usage: Usage, price: dict[str, float]) -> float:
    uncached = max(usage.input_tokens - usage.cached_tokens, 0)
    return (uncached * price["input"] + usage.cached_tokens * price.get("cached_input", price["input"])
            + usage.output_tokens * price["output"]) / TOKENS_PER_MILLION


def worst_case_cost(prompt: str, config: AIConfig) -> float:
    """Upper bound before sending: estimated input + the full output allowance."""
    return cost_usd(Usage(estimate_tokens(prompt), 0, config.max_output_tokens), config.price())


class Ledger:
    def __init__(self, project_root: Path) -> None:
        self.path = project_root / LEDGER_PATH

    def entries(self) -> list[dict[str, Any]]:
        if not self.path.is_file():
            return []
        return [json.loads(line) for line in self.path.read_text(encoding="utf-8").splitlines() if line.strip()]

    def month_spend(self, now: float | None = None) -> float:
        month = time.strftime("%Y-%m", time.gmtime(now or time.time()))
        return sum(e.get("cost_usd") or 0.0 for e in self.entries() if e.get("month") == month)

    def record(self, command: str, model: str, usage: Usage, cost: float | None) -> dict[str, Any]:
        now = time.time()
        entry = {
            "time": int(now), "month": time.strftime("%Y-%m", time.gmtime(now)), "command": command, "model": model,
            "input_tokens": usage.input_tokens, "cached_tokens": usage.cached_tokens,
            "output_tokens": usage.output_tokens, "cost_usd": round(cost, 6) if cost is not None else None,
        }
        self.path.parent.mkdir(parents=True, exist_ok=True)
        with self.path.open("a", encoding="utf-8") as fh:
            fh.write(json.dumps(entry) + "\n")
        return entry

    def check(self, estimated: float, config: AIConfig) -> None:
        if estimated > config.per_request_max_usd:
            raise BudgetExceeded(
                f"request could cost up to ${estimated:.4f}, above per_request_max_usd ${config.per_request_max_usd:.2f}. "
                "Shorten the context, lower max_output_tokens, or raise the limit in .ogk/ai.json.")
        spent = self.month_spend()
        if spent + estimated > config.monthly_budget_usd:
            raise BudgetExceeded(
                f"monthly budget ${config.monthly_budget_usd:.2f} would be exceeded (spent ${spent:.4f}, "
                f"this request up to ${estimated:.4f}).")
