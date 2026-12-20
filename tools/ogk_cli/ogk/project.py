"""Project discovery and the ogk.json manifest."""

from __future__ import annotations

import json
import re
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

MANIFEST_NAME = "ogk.json"
GODOT_PROJECT = "project.godot"
KIT_MARKER = Path("addons") / "opengamekit" / "plugin.cfg"

DEFAULT_MANIFEST: dict[str, Any] = {
    "name": "",
    "godot": {"min_version": "4.4"},
    "games": [],
    "tests": {"godot_dirs": ["res://tests/godot"], "python": ""},
    "validate": {
        "roots": ["addons", "examples", "game", "tests"],
        "framework_root": "addons/opengamekit",
        "max_file_lines": 300,
        "ignore": [],
    },
    "benchmarks": {"scene": "", "results_dir": "benchmarks/results"},
}


class ProjectError(Exception):
    """Raised when no usable project can be found."""


@dataclass
class Project:
    root: Path
    manifest: dict[str, Any] = field(default_factory=dict)

    @property
    def name(self) -> str:
        return self.manifest.get("name") or self.godot_setting("application", "config/name") or self.root.name

    def path(self, res_or_rel: str) -> Path:
        """Resolve a res:// path or a project-relative path to an absolute Path."""
        rel = res_or_rel[len("res://"):] if res_or_rel.startswith("res://") else res_or_rel
        return self.root / rel

    def res(self, path: Path) -> str:
        """Convert an absolute path inside the project to res:// form."""
        return "res://" + path.resolve().relative_to(self.root.resolve()).as_posix()

    def section(self, key: str) -> dict[str, Any]:
        merged = dict(DEFAULT_MANIFEST.get(key, {}))
        merged.update(self.manifest.get(key, {}))
        return merged

    def games(self) -> list[dict[str, Any]]:
        return list(self.manifest.get("games", []))

    def game(self, game_id: str | None) -> dict[str, Any]:
        games = self.games()
        if not games:
            raise ProjectError("ogk.json defines no games; add one under \"games\"")
        if game_id is None:
            return games[0]
        for game in games:
            if game.get("id") == game_id:
                return game
        raise ProjectError(f"unknown game '{game_id}'; known: {', '.join(g.get('id', '?') for g in games)}")

    def godot_setting(self, section: str, key: str) -> str | None:
        return parse_godot_project(self.root / GODOT_PROJECT).get(section, {}).get(key)


def find_project(start: Path | None = None) -> Project:
    """Walk up from start (default: cwd) to the first directory with project.godot."""
    here = (start or Path.cwd()).resolve()
    for candidate in [here, *here.parents]:
        if (candidate / GODOT_PROJECT).is_file():
            return Project(candidate, load_manifest(candidate))
    raise ProjectError(f"no {GODOT_PROJECT} found in {here} or its parents (run `ogk init` to create a project)")


def load_manifest(root: Path) -> dict[str, Any]:
    path = root / MANIFEST_NAME
    if not path.is_file():
        return {}
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        raise ProjectError(f"{path}: invalid JSON ({exc})") from exc
    if not isinstance(data, dict):
        raise ProjectError(f"{path}: top level must be an object")
    return data


def kit_root() -> Path:
    """Location of the OpenGameKit checkout this CLI belongs to (for templates/addon)."""
    here = Path(__file__).resolve()
    for candidate in here.parents:
        if (candidate / KIT_MARKER).is_file():
            return candidate
    raise ProjectError("cannot locate the OpenGameKit checkout; install the CLI from the repo with `pip install -e tools/ogk_cli`")


_SECTION_RE = re.compile(r"^\[(?P<name>[^\]]+)\]\s*$")
_VALUE_RE = re.compile(r"^(?P<key>[^=;#\s][^=]*)=(?P<value>.*)$")


def parse_godot_project(path: Path) -> dict[str, dict[str, str]]:
    """Minimal parser for project.godot (ConfigFile format). Values stay as raw strings,
    with surrounding quotes removed for plain strings."""
    sections: dict[str, dict[str, str]] = {}
    current = sections.setdefault("", {})
    if not path.is_file():
        return sections
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith(";"):
            continue
        section = _SECTION_RE.match(line)
        if section:
            current = sections.setdefault(section.group("name"), {})
            continue
        value = _VALUE_RE.match(line)
        if value:
            raw = value.group("value").strip()
            if len(raw) >= 2 and raw[0] == raw[-1] == '"':
                raw = raw[1:-1]
            current[value.group("key").strip()] = raw
    return sections


def autoloads(project: Project) -> dict[str, str]:
    """Autoload name -> res:// path (leading '*' singleton marker removed)."""
    raw = parse_godot_project(project.root / GODOT_PROJECT).get("autoload", {})
    return {name: value.lstrip("*") for name, value in raw.items()}
