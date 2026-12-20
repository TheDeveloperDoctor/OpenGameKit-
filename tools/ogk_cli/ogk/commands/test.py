"""ogk test: run headless Godot tests (and optionally the Python suite), emitting a
structured JSON report at .ogk/reports/test.json for humans and AI agents."""

from __future__ import annotations

import argparse
import json
import subprocess
import sys
from pathlib import Path
from typing import Any

from ogk import godot
from ogk.project import Project, find_project

RUNNER_SCENE = "res://addons/opengamekit/testing/test_runner.tscn"
TEST_SAVE_PATH = "user://ogk_test_save.json"
DEFAULT_REPORT = Path(".ogk") / "reports" / "test.json"
GODOT_TEST_TIMEOUT_S = 900
PYTHON_TEST_TIMEOUT_S = 900


def register(sub: argparse._SubParsersAction) -> None:
    p = sub.add_parser("test", help="run headless GDScript tests (and/or the Python CLI tests)")
    p.add_argument("--suite", choices=("godot", "python", "all"), default="godot")
    p.add_argument("--filter", default="", help="only run tests whose file+name contains this text")
    p.add_argument("--report", type=Path, default=None, help=f"report path (default {DEFAULT_REPORT})")
    p.add_argument("--reimport", action="store_true", help="force Godot's import step first")
    p.add_argument("--json", action="store_true", help="print the full JSON report")
    p.set_defaults(handler=run)


def run(args: argparse.Namespace) -> int:
    project = find_project()
    report_path = (args.report or project.root / DEFAULT_REPORT).resolve()
    report_path.parent.mkdir(parents=True, exist_ok=True)
    combined: dict[str, Any] = {"tool": "ogk test", "suites": {}}
    ok = True
    if args.suite in ("godot", "all"):
        godot_report = run_godot_tests(project, report_path.with_name("godot_tests.json"), args.filter, args.reimport)
        combined["suites"]["godot"] = godot_report
        ok = ok and godot_report["ok"]
    if args.suite in ("python", "all"):
        py = run_python_tests(project, args.filter)
        combined["suites"]["python"] = py
        ok = ok and py["ok"]
    combined["ok"] = ok
    report_path.write_text(json.dumps(combined, indent=2))
    if args.json:
        print(json.dumps(combined, indent=2))
    else:
        _print_human(combined, report_path)
    return 0 if ok else 1


def run_godot_tests(project: Project, report_path: Path, name_filter: str, reimport: bool) -> dict[str, Any]:
    binary = godot.find_godot()
    godot.ensure_imported(binary, project.root, force=reimport)
    if report_path.exists():
        report_path.unlink()
    user_args = [f"--report={report_path}", f"--ogk-save-path={TEST_SAVE_PATH}"]
    user_args += [f"--dir={d}" for d in project.section("tests").get("godot_dirs", [])]
    if name_filter:
        user_args.append(f"--filter={name_filter}")
    result = godot.run(binary, project.root, [RUNNER_SCENE, "--", *user_args], GODOT_TEST_TIMEOUT_S)
    output = result.stdout + result.stderr
    runtime_errors = godot.script_errors(output)
    if not report_path.is_file():
        return {"ok": False, "exit_code": result.returncode, "runtime_errors": runtime_errors,
                "error": "test runner produced no report", "output_tail": output[-4000:]}
    report = json.loads(report_path.read_text())
    report["runtime_errors"] = runtime_errors
    report["exit_code"] = result.returncode
    report["ok"] = result.returncode == 0 and not runtime_errors
    return report


def run_python_tests(project: Project, name_filter: str) -> dict[str, Any]:
    tests_dir = project.section("tests").get("python") or ""
    if not tests_dir or not (project.root / tests_dir).is_dir():
        return {"ok": True, "skipped": "no python test directory configured"}
    cmd = [sys.executable, "-m", "pytest", "-q", str(project.root / tests_dir)]
    if name_filter:
        cmd += ["-k", name_filter]
    try:
        result = subprocess.run(cmd, capture_output=True, text=True, timeout=PYTHON_TEST_TIMEOUT_S, cwd=project.root)
    except subprocess.TimeoutExpired:
        return {"ok": False, "error": f"pytest timed out after {PYTHON_TEST_TIMEOUT_S}s"}
    tail = (result.stdout + result.stderr).strip().splitlines()[-30:]
    return {"ok": result.returncode == 0, "exit_code": result.returncode, "output_tail": "\n".join(tail)}


def _print_human(report: dict[str, Any], path: Path) -> None:
    godot_report = report["suites"].get("godot")
    if godot_report:
        for r in godot_report.get("results", []):
            if r["status"] in ("failed", "error"):
                print(f"[{r['status'].upper()}] {r['file']}::{r['test']}")
                for m in r["messages"]:
                    print(f"    - {m}")
        for e in godot_report.get("runtime_errors", []):
            print(f"[SCRIPT ERROR] {e['message']}  {e['where']}")
        if "total" in godot_report:
            print(f"godot: {godot_report['passed']}/{godot_report['total']} passed, {godot_report['failed']} failed, "
                  f"{godot_report['pending']} pending, {godot_report['errors']} errors, "
                  f"{len(godot_report['runtime_errors'])} runtime script errors ({godot_report['duration_ms']} ms)")
        else:
            print(f"godot: {godot_report.get('error')}\n{godot_report.get('output_tail', '')}")
    py = report["suites"].get("python")
    if py:
        if py.get("skipped"):
            print(f"python: skipped ({py['skipped']})")
        else:
            last = (py.get("output_tail") or py.get("error", "")).splitlines()[-1:]
            print("python: " + (last[0] if last else "no output"))
    print(f"{'PASS' if report['ok'] else 'FAIL'} — report: {path}")
