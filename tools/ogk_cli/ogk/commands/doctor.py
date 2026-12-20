"""ogk doctor: check the local toolchain and explain how to fix what is missing."""

from __future__ import annotations

import argparse
import json
import os
import shutil
import sys
from dataclasses import asdict, dataclass
from pathlib import Path

from ogk.godot import GodotError, export_templates_dir, find_godot, godot_version
from ogk.project import ProjectError, find_project

MIN_PYTHON = (3, 10)


@dataclass
class Check:
    name: str
    status: str  # ok | warn | fail
    detail: str
    fix: str = ""


def register(sub: argparse._SubParsersAction) -> None:
    p = sub.add_parser("doctor", help="check Godot, Python, export templates and optional tools")
    p.add_argument("--json", action="store_true", help="machine-readable output")
    p.set_defaults(handler=run)


def run(args: argparse.Namespace) -> int:
    checks = collect_checks()
    if args.json:
        print(json.dumps([asdict(c) for c in checks], indent=2))
    else:
        icons = {"ok": "✔", "warn": "!", "fail": "✘"}
        for c in checks:
            print(f" {icons[c.status]} {c.name:<22} {c.detail}")
            if c.fix and c.status != "ok":
                print(f"   ↳ {c.fix}")
    return 1 if any(c.status == "fail" for c in checks) else 0


def collect_checks() -> list[Check]:
    checks = [_python()]
    project_check, min_version, project_root = _project()
    checks.append(project_check)
    checks.extend(_godot(min_version, project_root))
    checks.append(_tool("gdlint", "gdlint", "optional GDScript linter", "pip install 'gdtoolkit==4.*'"))
    checks.append(_tool("codex", "codex", "optional Codex CLI", "npm install -g @openai/codex  (see docs/codex.md)"))
    checks.append(_tool("git", "git", "version control", "install git from https://git-scm.com"))
    key = "set" if os.environ.get("OPENAI_API_KEY") else "not set (AI features stay off)"
    checks.append(Check("OPENAI_API_KEY", "ok", key))
    sdk = os.environ.get("ANDROID_HOME") or os.environ.get("ANDROID_SDK_ROOT")
    checks.append(Check("Android SDK", "ok" if sdk else "warn", sdk or "not configured", "needed only for Android export; see docs/platforms.md"))
    return checks


def _python() -> Check:
    version = ".".join(map(str, sys.version_info[:3]))
    ok = sys.version_info[:2] >= MIN_PYTHON
    return Check("Python", "ok" if ok else "fail", version, f"install Python {MIN_PYTHON[0]}.{MIN_PYTHON[1]}+")


def _project() -> tuple[Check, str, Path | None]:
    try:
        project = find_project()
    except ProjectError as exc:
        return Check("Project", "warn", str(exc), "cd into an OpenGameKit project or run `ogk init`"), "4.4", None
    min_version = project.section("godot").get("min_version", "4.4")
    return Check("Project", "ok", f"{project.name} ({project.root})"), min_version, project.root


def _godot(min_version: str, project_root: Path | None) -> list[Check]:
    try:
        binary = find_godot()
        version = godot_version(binary)
    except (GodotError, OSError) as exc:
        return [Check("Godot", "fail", str(exc), "https://godotengine.org/download (set $OGK_GODOT to a custom path)")]
    checks = [Check(
        "Godot", "ok" if version.at_least(min_version) else "fail",
        f"{version.short}.{version.status} at {binary}", f"this project needs Godot {min_version}+",
    )]
    templates = export_templates_dir() / version.template_dir_name
    checks.append(Check(
        "Export templates", "ok" if templates.is_dir() else "warn", str(templates),
        "Editor → Manage Export Templates → Download (needed only for `ogk build`)",
    ))
    if project_root is not None:
        cache = project_root / ".godot" / "global_script_class_cache.cfg"
        checks.append(Check(
            "Import cache", "ok" if cache.is_file() else "warn",
            "present" if cache.is_file() else "missing (fresh clone)",
            "`ogk test` imports automatically, or run: godot --headless --path . --import",
        ))
    return checks


def _tool(name: str, binary: str, purpose: str, fix: str) -> Check:
    found = shutil.which(binary)
    return Check(name, "ok" if found else "warn", found or f"not found ({purpose})", fix)
