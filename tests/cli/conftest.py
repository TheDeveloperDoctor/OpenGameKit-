"""Shared fixtures: put the CLI on sys.path and build throwaway projects."""

from __future__ import annotations

import json
import sys
from pathlib import Path

import pytest

REPO = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO / "tools" / "ogk_cli"))

SCHEMAS = REPO / "addons" / "opengamekit" / "schemas"


@pytest.fixture
def repo() -> Path:
    return REPO


@pytest.fixture
def make_project(tmp_path: Path, monkeypatch: pytest.MonkeyPatch):
    """Factory: make_project({relative_path: content}) -> root. cwd moves into the project."""

    def _make(files: dict[str, str], manifest: dict | None = None) -> Path:
        root = tmp_path / "proj"
        root.mkdir()
        (root / "project.godot").write_text(files.pop("project.godot", '[application]\nconfig/name="Test"\n'))
        (root / "addons/opengamekit/schemas").mkdir(parents=True)
        for schema in SCHEMAS.glob("*.json"):
            (root / "addons/opengamekit/schemas" / schema.name).write_text(schema.read_text())
        for rel, content in files.items():
            path = root / rel
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(content)
        if manifest is not None:
            (root / "ogk.json").write_text(json.dumps(manifest))
        monkeypatch.chdir(root)
        return root

    return _make
