"""ogk benchmark: run the project's benchmark scene, save results, compare to a baseline."""

from __future__ import annotations

import argparse
import json
import time
from pathlib import Path
from typing import Any

from ogk import godot
from ogk.project import find_project

BENCH_TIMEOUT_S = 900
DEFAULT_THRESHOLD_PCT = 15.0
COMPARED_METRICS = (("game_scene", "p50_ms"), ("game_scene", "p95_ms"), ("game_scene", "p99_ms"))


def register(sub: argparse._SubParsersAction) -> None:
    p = sub.add_parser("benchmark", help="run the benchmark scene headless and report CPU frame times")
    p.add_argument("--frames", type=int, default=1800)
    p.add_argument("--seed", type=int, default=7)
    p.add_argument("--save", action="store_true", help="store the result under benchmarks/results/")
    p.add_argument("--compare", type=Path, help="baseline result JSON to compare against")
    p.add_argument("--threshold", type=float, default=DEFAULT_THRESHOLD_PCT, help="regression threshold in percent")
    p.add_argument("--json", action="store_true")
    p.set_defaults(handler=run)


def run(args: argparse.Namespace) -> int:
    project = find_project()
    cfg = project.section("benchmarks")
    scene = cfg.get("scene")
    if not scene:
        print("ogk: no benchmarks.scene configured in ogk.json")
        return 2
    binary = godot.find_godot()
    godot.ensure_imported(binary, project.root)
    out_dir = project.root / ".ogk" / "reports"
    out_dir.mkdir(parents=True, exist_ok=True)
    report_path = out_dir / "benchmark.json"
    user_args = [f"--report={report_path}", f"--frames={args.frames}", f"--seed={args.seed}",
                 "--ogk-save-path=user://ogk_test_save.json"]
    result = godot.run(binary, project.root, [scene, "--", *user_args], BENCH_TIMEOUT_S)
    errors = godot.script_errors(result.stdout + result.stderr)
    if not report_path.is_file() or errors:
        print("benchmark failed:", errors or result.stdout[-2000:])
        return 1
    report = json.loads(report_path.read_text())
    if args.save:
        saved = project.root / cfg.get("results_dir", "benchmarks/results") / f"{time.strftime('%Y%m%d-%H%M%S')}.json"
        saved.parent.mkdir(parents=True, exist_ok=True)
        saved.write_text(json.dumps(report, indent=2))
        print(f"saved {saved}")
    regressions = compare(report, json.loads(args.compare.read_text()), args.threshold) if args.compare else []
    if args.json:
        print(json.dumps({"report": report, "regressions": regressions}, indent=2))
    else:
        _print_human(report, regressions)
    return 1 if regressions else 0


def compare(current: dict[str, Any], baseline: dict[str, Any], threshold_pct: float) -> list[dict[str, Any]]:
    """Metrics that got slower than baseline by more than threshold_pct."""
    regressions = []
    for section, key in COMPARED_METRICS:
        old = baseline.get(section, {}).get(key)
        new = current.get(section, {}).get(key)
        if not old or new is None:
            continue
        change = (new - old) / old * 100.0
        if change > threshold_pct:
            regressions.append({"metric": f"{section}.{key}", "baseline": old, "current": new, "change_pct": round(change, 1)})
    return regressions


def _print_human(report: dict[str, Any], regressions: list[dict[str, Any]]) -> None:
    env = report["environment"]
    g = report["game_scene"]
    print(f"Godot {env['godot']} · {env['cpu']} ({env['cores']} cores) · {env['display_driver']} · debug={env['debug_build']}")
    print(f"game scene, {g['count']} frames (CPU only, no GPU): avg {g['avg_ms']:.3f} ms · p50 {g['p50_ms']:.3f} · "
          f"p95 {g['p95_ms']:.3f} · p99 {g['p99_ms']:.3f} · max {g['max_ms']:.3f} · peak nodes {g['max_nodes']}")
    for name, m in report["micro"].items():
        print(f"  {name:<22} {m['us_each']:>10.2f} µs each  ({m['per_second']:,.0f} {m['unit']}/s)")
    for r in regressions:
        print(f"REGRESSION {r['metric']}: {r['baseline']:.3f} → {r['current']:.3f} ms (+{r['change_pct']}%)")
