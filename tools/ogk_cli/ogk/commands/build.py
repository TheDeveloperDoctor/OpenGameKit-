"""ogk build: export a preset from export_presets.cfg with preflight checks."""

from __future__ import annotations

import argparse
import re
from pathlib import Path

from ogk import godot
from ogk.project import find_project

EXPORT_TIMEOUT_S = 1800
PRESET_RE = re.compile(r'^\[preset\.(\d+)\]\s*$')
KEY_RE = re.compile(r'^(\w+)="(.*)"\s*$')


def register(sub: argparse._SubParsersAction) -> None:
    p = sub.add_parser("build", help="export a preset (e.g. Web, Linux, Windows, Android)")
    p.add_argument("preset", nargs="?", help="preset name; omit to list presets")
    p.add_argument("--out", type=Path, help="override the preset's export path")
    p.add_argument("--debug", action="store_true", help="debug export instead of release")
    p.set_defaults(handler=run)


def read_presets(path: Path) -> list[dict[str, str]]:
    presets: list[dict[str, str]] = []
    current: dict[str, str] | None = None
    if not path.is_file():
        return presets
    for line in path.read_text(encoding="utf-8").splitlines():
        if PRESET_RE.match(line):
            current = {}
            presets.append(current)
        elif line.startswith("["):
            current = None
        elif current is not None and (m := KEY_RE.match(line)):
            current[m.group(1)] = m.group(2)
    return presets


def run(args: argparse.Namespace) -> int:
    project = find_project()
    presets = read_presets(project.root / "export_presets.cfg")
    if not args.preset:
        for p in presets:
            print(f"{p.get('name'):<12} platform={p.get('platform'):<10} → {p.get('export_path')}")
        return 0 if presets else 1
    preset = next((p for p in presets if p.get("name") == args.preset), None)
    if preset is None:
        print(f"ogk: unknown preset '{args.preset}'. Available: {', '.join(p.get('name', '?') for p in presets)}")
        return 2
    binary = godot.find_godot()
    version = godot.godot_version(binary)
    templates = godot.export_templates_dir() / version.template_dir_name
    if not templates.is_dir():
        print(f"ogk: export templates for {version.template_dir_name} not installed at {templates}.\n"
              "     Godot editor → Editor → Manage Export Templates → Download and Install.")
        return 2
    out = (args.out or project.path(preset.get("export_path", ""))).resolve()
    out.parent.mkdir(parents=True, exist_ok=True)
    _keep_out_of_import(project.root, out)
    godot.ensure_imported(binary, project.root)
    flag = "--export-debug" if args.debug else "--export-release"
    result = godot.run(binary, project.root, [flag, args.preset, str(out)], EXPORT_TIMEOUT_S)
    output = result.stdout + result.stderr
    if result.returncode != 0 or not out.exists():
        print(output[-4000:])
        print(f"ogk: export failed (exit {result.returncode})")
        return 1
    size = sum(f.stat().st_size for f in out.parent.rglob("*") if f.is_file())
    print(f"exported {args.preset} → {out} ({size / 1_048_576:.1f} MB in {out.parent})")
    return 0


def _keep_out_of_import(project_root: Path, out: Path) -> None:
    """Exports inside the project would otherwise be re-imported by Godot as assets."""
    try:
        top = out.relative_to(project_root.resolve()).parts[0]
    except ValueError:
        return
    marker = project_root / top / ".gdignore"
    if not marker.exists():
        marker.touch()
