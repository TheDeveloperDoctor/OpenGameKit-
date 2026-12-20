"""ogk ai: optional OpenAI/Codex assistance with model selection, cost estimates and spending limits.

Everything else in OpenGameKit works without an API key. Use --dry-run to see the
exact prompt and a worst-case cost without sending anything.
"""

from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import tempfile
from pathlib import Path

from ogk.ai.budget import BudgetExceeded, Ledger, Usage, cost_usd, estimate_tokens, worst_case_cost
from ogk.ai.client import AIRequestError, ResponsesClient
from ogk.ai.config import PRICING_SOURCE, AIConfigError, api_key, load_config
from ogk.ai.prompts import TASKS, build_input
from ogk.commands.context import build_context, render_markdown
from ogk.project import find_project
from ogk.specs import MECHANIC_SCHEMA, load_schema, validate as schema_validate

CODEX_TIMEOUT_S = 3600


def register(sub: argparse._SubParsersAction) -> None:
    p = sub.add_parser("ai", help="optional OpenAI/Codex helpers (requires OPENAI_API_KEY or Codex CLI)")
    tasks = p.add_subparsers(dest="task", required=True, metavar="<task>")
    status = tasks.add_parser("status", help="show model, pricing, budget and spend")
    status.set_defaults(handler=run_status)
    for name, task in TASKS.items():
        t = tasks.add_parser(name, help=task.instructions.split(". ")[-1][:70])
        if task.needs_file:
            t.add_argument("file", type=Path, help="input file (report JSON or source)")
            t.add_argument("question", nargs="?", default="")
        else:
            t.add_argument("question", nargs="?" if name == "explain" else None, default="")
        t.add_argument("--model", help="override the configured model")
        t.add_argument("--max-output-tokens", type=int)
        t.add_argument("--dry-run", action="store_true", help="print prompt and cost estimate; send nothing")
        t.add_argument("--out", type=Path, help="write the answer to a file")
        t.set_defaults(handler=run_task)
    codex = tasks.add_parser("codex", help="run Codex CLI non-interactively with OGK project context")
    codex.add_argument("task_text", metavar="task")
    codex.add_argument("--write", action="store_true", help="allow Codex to edit files (workspace-write sandbox)")
    codex.add_argument("--dry-run", action="store_true")
    codex.set_defaults(handler=run_codex)


def run_status(_args: argparse.Namespace) -> int:
    project = find_project()
    try:
        config = load_config(project.root)
    except AIConfigError as exc:
        print(f"ogk ai: {exc}")
        return 2
    ledger = Ledger(project.root)
    entries = ledger.entries()
    print(f"model: {config.model}   max_output_tokens: {config.max_output_tokens}")
    price = config.pricing.get(config.model)
    print(f"price (USD / 1M tokens): {price or 'unknown — add to .ogk/ai.json'}   source: {PRICING_SOURCE}")
    print(f"budget: ${config.monthly_budget_usd:.2f}/month, ${config.per_request_max_usd:.2f}/request; "
          f"spent this month: ${ledger.month_spend():.4f}")
    print(f"requests logged: {len(entries)}  tokens in/out: {sum(e['input_tokens'] for e in entries):,}/"
          f"{sum(e['output_tokens'] for e in entries):,}")
    try:
        api_key()
        print("OPENAI_API_KEY: set")
    except AIConfigError:
        print("OPENAI_API_KEY: not set (AI features disabled; everything else works)")
    print(f"codex CLI: {shutil.which('codex') or 'not found'}")
    return 0


def run_task(args: argparse.Namespace) -> int:
    project = find_project()
    task = TASKS[args.task]
    try:
        config = load_config(project.root, {"model": args.model, "max_output_tokens": args.max_output_tokens})
        schema = load_schema(project.root, MECHANIC_SCHEMA) if task.name == "spec" else None
        file_path = getattr(args, "file", None)
        if file_path is not None and not file_path.is_file():
            print(f"ogk: {file_path} not found")
            return 2
        prompt = build_input(task, render_markdown(build_context(project)), args.question, file_path, config.max_context_chars, schema)
        estimate = worst_case_cost(prompt, config)
        if args.dry_run:
            print(prompt)
            print(f"\n--- dry run: model {config.model}, ~{estimate_tokens(prompt):,} input tokens (estimate), "
                  f"worst-case cost ${estimate:.4f}; nothing was sent ---")
            return 0
        ledger = Ledger(project.root)
        ledger.check(estimate, config)
        result = ResponsesClient(config, api_key()).create(task.instructions, prompt)
    except (AIConfigError, BudgetExceeded, AIRequestError) as exc:
        print(f"ogk ai: {exc}")
        return 2
    cost = cost_usd(result.usage, config.price())
    ledger.record(f"ai {task.name}", result.model or config.model, result.usage, cost)
    text = result.text
    if task.name == "spec":
        text = _check_spec(text, schema or {})
    if args.out:
        args.out.write_text(text + "\n", encoding="utf-8")
        print(f"wrote {args.out}")
    else:
        print(text)
    print(f"\n[{result.model or config.model}: {result.usage.input_tokens:,} in "
          f"({result.usage.cached_tokens:,} cached) / {result.usage.output_tokens:,} out · ${cost:.4f}]")
    return 0


def _check_spec(text: str, schema: dict) -> str:
    """Validate generated specs before anyone relies on them."""
    body = text.strip().removeprefix("```json").removeprefix("```").removesuffix("```").strip()
    try:
        spec = json.loads(body)
    except json.JSONDecodeError as exc:
        print(f"warning: model output is not valid JSON ({exc}); review before use")
        return text
    errors = schema_validate(spec, schema)
    for err in errors:
        print(f"warning: spec schema: {err}")
    return json.dumps(spec, indent=2)


def run_codex(args: argparse.Namespace) -> int:
    project = find_project()
    codex = shutil.which("codex")
    if codex is None:
        print("ogk: Codex CLI not found. Install it (see docs/codex.md) or use `ogk ai ask`.")
        return 2
    context_dir = project.root / ".ogk"
    context_dir.mkdir(exist_ok=True)
    (context_dir / "context.md").write_text(render_markdown(build_context(project)))
    prompt = (
        "Read AGENTS.md and .ogk/context.md first, and use the matching skill in .agents/skills.\n"
        f"Task: {args.task_text}\n"
        "When done, run `python3 scripts/ogk.py validate` and `python3 scripts/ogk.py test` and fix any failures. "
        "Summarise what changed and the test results."
    )
    with tempfile.TemporaryDirectory() as tmp:
        last_message = Path(tmp) / "last.txt"
        cmd = [codex, "exec", "--json", "-o", str(last_message)]
        if args.write:
            cmd += ["--sandbox", "workspace-write"]
        cmd.append(prompt)
        if args.dry_run:
            print(" ".join(cmd[:-1]) + " <prompt>\n\n" + prompt)
            return 0
        try:
            result = subprocess.run(cmd, cwd=project.root, capture_output=True, text=True, timeout=CODEX_TIMEOUT_S)
        except subprocess.TimeoutExpired:
            print(f"ogk: codex timed out after {CODEX_TIMEOUT_S}s")
            return 1
        usage = _codex_usage(result.stdout)
        Ledger(project.root).record("ai codex", "codex", usage, None)
        print(last_message.read_text() if last_message.is_file() else result.stdout[-4000:])
    print(f"\n[codex: {usage.input_tokens:,} in ({usage.cached_tokens:,} cached) / {usage.output_tokens:,} out; "
          "cost is billed by your Codex plan/API account and not estimated here]")
    return result.returncode


def _codex_usage(jsonl: str) -> Usage:
    """Sum usage from `turn.completed` events of `codex exec --json`."""
    totals = {"input_tokens": 0, "cached_input_tokens": 0, "output_tokens": 0}
    for line in jsonl.splitlines():
        try:
            event = json.loads(line)
        except json.JSONDecodeError:
            continue
        if event.get("type") == "turn.completed":
            for key in totals:
                totals[key] += int((event.get("usage") or {}).get(key, 0))
    return Usage(totals["input_tokens"], totals["cached_input_tokens"], totals["output_tokens"])
