"""ogk context: generate a compact, always-current map of the project for AI agents.

Writes .ogk/context.md (for reading) and .ogk/context.json (for tools). Everything
is derived from the files on disk, so it never drifts from the code.
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path
from typing import Any

from ogk.gdscan import ScriptInfo, iter_scripts, scan_file
from ogk.project import Project, autoloads, find_project, parse_godot_project
from ogk.scenes import iter_scenes, scan_scene
from ogk.specs import load_json

OUT_DIR = Path(".ogk")
TEST_REPORT = OUT_DIR / "reports" / "godot_tests.json"


def register(sub: argparse._SubParsersAction) -> None:
    p = sub.add_parser("context", help="generate .ogk/context.md/.json: classes, scenes, specs, tests")
    p.add_argument("--stdout", action="store_true", help="print markdown instead of writing files")
    p.add_argument("--json", action="store_true", help="with --stdout, print JSON instead of markdown")
    p.set_defaults(handler=run)


def run(args: argparse.Namespace) -> int:
    project = find_project()
    data = build_context(project)
    markdown = render_markdown(data)
    if args.stdout:
        print(json.dumps(data, indent=2) if args.json else markdown)
        return 0
    out = project.root / OUT_DIR
    out.mkdir(exist_ok=True)
    (out / "context.json").write_text(json.dumps(data, indent=2))
    (out / "context.md").write_text(markdown)
    print(f"wrote {out / 'context.md'} ({len(markdown):,} chars) and context.json "
          f"[{len(data['classes'])} classes, {len(data['scenes'])} scenes, {len(data['tests'])} test files]")
    return 0


def build_context(project: Project) -> dict[str, Any]:
    roots = [project.root / r for r in project.section("validate")["roots"]]
    scripts = [scan_file(p) for p in iter_scripts(roots)]
    settings = parse_godot_project(project.root / "project.godot")
    return {
        "project": {
            "name": project.name,
            "root": str(project.root),
            "main_scene": settings.get("application", {}).get("run/main_scene", ""),
            "godot_min_version": project.section("godot").get("min_version"),
            "renderer": settings.get("rendering", {}).get("renderer/rendering_method", "forward_plus (default)"),
            "viewport": [settings.get("display", {}).get("window/size/viewport_width"),
                         settings.get("display", {}).get("window/size/viewport_height")],
            "autoloads": autoloads(project),
        },
        "games": [_game_summary(project, g) for g in project.games()],
        "classes": [_class_entry(project, s) for s in scripts if s.class_name and not _is_test(project, s)],
        "scenes": [_scene_entry(project, p) for p in iter_scenes(roots) if p.suffix == ".tscn"],
        "tests": [_test_entry(project, s) for s in scripts if _is_test(project, s)],
        "last_test_run": _last_test_run(project),
    }


def _is_test(project: Project, info: ScriptInfo) -> bool:
    return info.path.name.startswith("test_") and info.extends == "OGKTestCase"


def _class_entry(project: Project, s: ScriptInfo) -> dict[str, Any]:
    return {
        "class": s.class_name,
        "file": project.res(s.path),
        "extends": s.extends,
        "summary": s.summary(),
        "signals": s.signals,
        "methods": [f.signature() for f in s.funcs if f.public],
        "exports": [v.name for v in s.vars if v.exported],
    }


def _scene_entry(project: Project, path: Path) -> dict[str, Any]:
    scene = scan_scene(path)
    root = scene.root()
    return {
        "scene": project.res(path),
        "root": f"{root.name} ({root.type or 'instance'})" if root else "",
        "script": root.script if root else None,
        "nodes": [f"{n.parent + '/' if n.parent and n.parent != '.' else ''}{n.name}: {n.type or n.instance}" for n in scene.nodes[1:]],
    }


def _test_entry(project: Project, s: ScriptInfo) -> dict[str, Any]:
    return {"file": project.res(s.path), "tests": [f.name for f in s.funcs if f.name.startswith("test_")]}


def _game_summary(project: Project, game: dict[str, Any]) -> dict[str, Any]:
    summary: dict[str, Any] = {"id": game.get("id"), "path": game.get("path"), "spec": game.get("spec")}
    spec_path = project.path(game.get("spec", ""))
    if not spec_path.is_file():
        return summary
    spec = load_json(spec_path)
    summary.update({k: spec.get(k) for k in ("title", "pitch", "controls", "session", "systems_used")})
    mechanics = []
    for rel in spec.get("mechanics", []):
        mech_path = spec_path.parent / rel
        if mech_path.is_file():
            m = load_json(mech_path)
            mechanics.append({"id": m.get("id"), "status": m.get("status"), "summary": m.get("summary"), "spec": rel})
    summary["mechanics"] = mechanics
    return summary


def _last_test_run(project: Project) -> dict[str, Any] | None:
    path = project.root / TEST_REPORT
    if not path.is_file():
        return None
    report = json.loads(path.read_text())
    return {k: report.get(k) for k in ("total", "passed", "failed", "pending", "errors")}


def render_markdown(data: dict[str, Any]) -> str:
    p = data["project"]
    out = [
        f"# Project context: {p['name']}",
        "",
        "_Generated by `ogk context`. Do not edit; regenerate after changes._",
        "",
        f"- Main scene: `{p['main_scene']}`",
        f"- Godot: {p['godot_min_version']}+ · renderer `{p['renderer']}` · viewport {p['viewport'][0]}×{p['viewport'][1]}",
        "- Autoloads: " + (", ".join(f"`{k}` → `{v}`" for k, v in p["autoloads"].items()) or "none"),
    ]
    if data["last_test_run"]:
        out.append(f"- Last `ogk test`: {data['last_test_run']}")
    for g in data["games"]:
        out += ["", f"## Game `{g['id']}` — {g.get('title') or ''}", "", g.get("pitch") or "", ""]
        for m in g.get("mechanics", []):
            out.append(f"- mechanic **{m['id']}** ({m['status']}): {m['summary']} — `{m['spec']}`")
        if g.get("systems_used"):
            out.append("- framework systems used: " + ", ".join(g["systems_used"]))
    out += ["", "## Classes", ""]
    for c in data["classes"]:
        out.append(f"### {c['class']} ({c['extends']}) — `{c['file']}`")
        if c["summary"]:
            out.append(c["summary"])
        if c["signals"]:
            out.append("- signals: " + "; ".join(c["signals"]))
        for m in c["methods"]:
            out.append(f"- `{m}`")
        out.append("")
    out += ["## Scenes", ""]
    for s in data["scenes"]:
        out.append(f"- `{s['scene']}` root {s['root']}" + (f" script `{s['script']}`" if s["script"] else ""))
        for n in s["nodes"]:
            out.append(f"  - {n}")
    out += ["", "## Tests", ""]
    for t in data["tests"]:
        out.append(f"- `{t['file']}`: {len(t['tests'])} tests")
    return "\n".join(out) + "\n"
