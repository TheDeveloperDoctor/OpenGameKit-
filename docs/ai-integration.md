# Optional AI integration (`ogk ai`)

`ogk ai` can send questions about your project to an OpenAI model, with your project map attached.
It estimates the cost first and enforces spending limits.

**Everything else in OpenGameKit works without it.** No API key is needed to build, test, validate,
benchmark or export. Nothing is sent anywhere unless you run an `ogk ai` task without `--dry-run`.

```bash
ogk ai status                                         # model, prices, budget, spend (offline)
ogk ai ask "what does FoldbackSim do" --dry-run       # see the prompt and worst-case cost (offline)
ogk ai ask "what does FoldbackSim do"                 # send it (needs OPENAI_API_KEY)
```

## API key

The key comes **only** from the `OPENAI_API_KEY` environment variable:

```bash
export OPENAI_API_KEY="..."          # Linux / macOS, current shell
```

```powershell
$env:OPENAI_API_KEY = "..."          # Windows PowerShell, current session
```

Never put the key in a file in the project. `ogk ai` refuses to load `.ogk/ai.json` if it contains
`api_key` or anything that looks like a key (`sk-...`). `ogk doctor` and `ogk ai status` only say
whether the key is set. They never print it.

## Tasks

| Task | Arguments | What it asks the model |
|---|---|---|
| `ask` | `question` | answer concisely, citing file paths |
| `explain` | `[question]` | explain the architecture: main systems, data flow, where to add features |
| `diagnose` | `file [question]` | for each failure in a test or validation report: likely root cause, file to change, minimal fix |
| `perf` | `file [question]` | read an `ogk benchmark` report: costliest areas, what the numbers can and cannot show, optimisations for low-end phones |
| `review` | `file [question]` | review a file for bugs, typing gaps, per-frame waste and testability. May propose a unified diff |
| `test` | `file [question]` | write `OGKTestCase` tests for the file. Output only GDScript |
| `spec` | `question` | write a mechanic spec as JSON that matches `mechanic_spec.schema.json` |
| `docs` | `question` | improve `##` doc comments without changing code |

Options for every task:

| Option | Effect |
|---|---|
| `--model M` | use another model for this request (it needs a price, see below) |
| `--max-output-tokens N` | cap the answer length (and the worst-case cost) |
| `--dry-run` | print the full prompt and the cost estimate, and send nothing |
| `--out FILE` | write the answer to a file instead of the terminal |

Examples:

```bash
ogk test || ogk ai diagnose .ogk/reports/test.json
ogk validate --json > /tmp/validate.json; ogk ai diagnose /tmp/validate.json
ogk ai perf .ogk/reports/benchmark.json "is p99 a problem for a 60 fps target?"
ogk ai review examples/foldback/scripts/view/foldback_world.gd
ogk ai test addons/opengamekit/scoring/combo_tracker.gd --out /tmp/test_combo_ai.gd
ogk ai spec "a slow-motion pickup that halves speed for 2 seconds" --out /tmp/slowmo.json
```

Every prompt starts with the shared instructions: typed GDScript, pure `RefCounted` rules, no
framework-to-game references, tests required, and "only reference classes, files and APIs that
appear in the provided project context". Then comes the project map from `ogk context`, cut to
`max_context_chars`. Then the file (for tasks that take one) and your question. For `spec`, the
mechanic JSON Schema is included and the answer is checked against it. Schema problems are printed
as `warning: spec schema: ...`.

`ogk ai docs FILE` takes the GDScript file to document and returns the whole file with improved
`##` comments. Review it and diff it before you replace anything.

AI output can be wrong. Review it, and run `ogk validate` and `ogk test` before you keep anything.

## How a request is sent

`ogk` calls the OpenAI **Responses API** with the Python standard library:

```text
POST https://api.openai.com/v1/responses
Authorization: Bearer $OPENAI_API_KEY
{"model": "...", "instructions": "<task instructions>", "input": "<prompt>", "max_output_tokens": 4000}
```

- The answer text is collected from `output[]` items of type `message`, from their `content[]`
  parts of type `output_text`.
- If the response is `incomplete` and has no text, you get an error suggesting a higher
  `max_output_tokens`.
- Timeouts and retries: each attempt times out after `timeout_s` (90 s). Status codes 408, 409, 429,
  500, 502, 503 and 504, and network errors, are retried up to `max_retries` (3) times. Waits use
  exponential backoff (1 s, 2 s, 4 s and so on, capped at 20 s) with random jitter.
- Usage is read from the response: `input_tokens`, `input_tokens_details.cached_tokens` and
  `output_tokens`.

After the answer, `ogk` prints the real usage and cost:

```text
[<model>: <input> in (<cached> cached) / <output> out · $<cost>]
```

## Models and prices

The default model is **`gpt-6.1-terra`**. It was chosen as a budget-friendly default for developers
with little money to spare. The built-in price table (USD per 1 million tokens) is in
`tools/ogk_cli/ogk/ai/config.py`:

| Model | Input | Cached input | Output |
|---|---|---|---|
| `gpt-6.3-astra` | 8.00 | 0.40 | 40.00 |
| `gpt-6.1-terra` (default) | 1.00 | 0.05 | 5.00 |
| `gpt-6-luna` | 0.10 | 0.01 | 0.50 |

Source: <https://developers.openai.com/api/docs/pricing> (Standard tier, short context), checked on
**2026-12-20**. The model IDs were taken from
<https://developers.openai.com/api/docs/guides/latest-model> and
<https://developers.openai.com/api/docs/guides/reasoning>.

**Prices change. Check the current pricing page before you rely on these numbers**, and override
them in `.ogk/ai.json` if they differ. `ogk ai status` prints the price in use and the source.

## Cost estimates and budgets

Before sending, `ogk` computes a **worst-case cost**: the estimated input tokens (prompt characters
÷ 4) plus the full `max_output_tokens` allowance, with no cache discount. Two checks then run:

1. **Per request:** if the worst case is above `per_request_max_usd` (default $0.50), the request is
   refused.
2. **Per month:** if this month's recorded spend plus the worst case would go over
   `monthly_budget_usd` (default $5.00), the request is refused. Months are calendar months in UTC.

After a successful request, the **actual** cost is calculated from the reported usage
(uncached input × input price + cached tokens × cached price + output × output price) and appended
to `.ogk/ai_usage.jsonl`:

```json
{"time": 1797739200, "month": "2026-12", "command": "ai ask", "model": "gpt-6.1-terra", "input_tokens": 5513, "cached_tokens": 0, "output_tokens": 412, "cost_usd": 0.007573}
```

(That line shows the format only. It is not a real logged request.) The budget checks run only
when a request would really be sent, not with `--dry-run`. Delete the ledger file and the monthly
history is gone, so keep it if you rely on the monthly limit.

Real dry run from this repository:

```text
--- dry run: model gpt-6.1-terra, ~5,513 input tokens (estimate), worst-case cost $0.0255; nothing was sent ---
```

At the default prices, about $0.0055 of that is input and $0.0200 is the 4000-token output
allowance. Lower `--max-output-tokens` and the worst case drops with it.

## `.ogk/ai.json`

Optional. Every key is optional, and unknown keys are rejected (`unknown AI setting '...'`):

```json
{
  "model": "gpt-6-luna",
  "max_output_tokens": 2000,
  "monthly_budget_usd": 2.0,
  "per_request_max_usd": 0.10,
  "base_url": "https://api.openai.com/v1",
  "timeout_s": 90,
  "max_retries": 3,
  "max_context_chars": 60000,
  "pricing": {
    "my-model-id": {"input": 0.50, "cached_input": 0.05, "output": 2.00}
  }
}
```

| Key | Default | Meaning |
|---|---|---|
| `model` | `gpt-6.1-terra` | model ID sent to the API |
| `max_output_tokens` | 4000 | output cap per request (at least 16) |
| `monthly_budget_usd` | 5.00 | monthly spending limit |
| `per_request_max_usd` | 0.50 | worst-case limit per request |
| `base_url` | `https://api.openai.com/v1` | API base; `/responses` is appended |
| `timeout_s` | 90.0 | seconds per attempt |
| `max_retries` | 3 | retries after the first attempt |
| `max_context_chars` | 60000 | size limit for the prompt's project context |
| `pricing` | built-in table | USD per 1M tokens. Your entries are merged over the built-in ones |

A model without a price cannot be used: `no pricing for model '...'`. That is deliberate, because
the spending limits cannot work without a price.

`.ogk/` is git-ignored, so this file stays on your machine.

## Status

```text
$ ogk ai status
model: gpt-6.1-terra   max_output_tokens: 4000
price (USD / 1M tokens): {'input': 1.0, 'cached_input': 0.05, 'output': 5.0}   source: https://developers.openai.com/api/docs/pricing (checked 2026-12-20)
budget: $5.00/month, $0.50/request; spent this month: $0.0000
requests logged: 0  tokens in/out: 0/0
OPENAI_API_KEY: not set (AI features disabled; everything else works)
codex CLI: /home/doctor/.local/bin/codex
```

## Codex

`ogk ai codex "task"` runs the Codex CLI instead of calling the API directly. Its usage is logged to
the same ledger without a cost. See [codex.md](codex.md).
