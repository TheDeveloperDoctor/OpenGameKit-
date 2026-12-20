"""Minimal reader for Godot text scenes/resources (.tscn/.tres)."""

from __future__ import annotations

import re
from dataclasses import dataclass, field
from pathlib import Path

EXT_RESOURCE_RE = re.compile(r'^\[ext_resource\b(?P<attrs>[^\]]*)\]')
NODE_RE = re.compile(r'^\[node\b(?P<attrs>[^\]]*)\]')
HEADER_RE = re.compile(r'^\[gd_(scene|resource)\b(?P<attrs>[^\]]*)\]')
ATTR_RE = re.compile(r'(\w+)=("(?:[^"\\]|\\.)*"|\S+)')
SCRIPT_PROP_RE = re.compile(r'^script\s*=\s*ExtResource\(\s*"?(?P<id>[^")\s]+)"?\s*\)')


def _attrs(text: str) -> dict[str, str]:
    return {k: v.strip('"') for k, v in ATTR_RE.findall(text)}


@dataclass
class ExtResource:
    id: str
    type: str
    path: str
    line: int


@dataclass
class SceneNode:
    name: str
    type: str
    parent: str | None
    instance: str | None
    script: str | None
    line: int


@dataclass
class SceneInfo:
    path: Path
    kind: str = ""
    resources: list[ExtResource] = field(default_factory=list)
    nodes: list[SceneNode] = field(default_factory=list)

    def root(self) -> SceneNode | None:
        return next((n for n in self.nodes if n.parent is None), None)

    def resource_path(self, res_id: str | None) -> str | None:
        return next((r.path for r in self.resources if r.id == res_id), None) if res_id else None


def scan_scene(path: Path) -> SceneInfo:
    info = SceneInfo(path=path)
    current: SceneNode | None = None
    for lineno, line in enumerate(path.read_text(encoding="utf-8").splitlines(), start=1):
        if (m := HEADER_RE.match(line)):
            info.kind = m.group(1)
        elif (m := EXT_RESOURCE_RE.match(line)):
            a = _attrs(m.group("attrs"))
            info.resources.append(ExtResource(a.get("id", ""), a.get("type", ""), a.get("path", ""), lineno))
        elif (m := NODE_RE.match(line)):
            a = _attrs(m.group("attrs"))
            instance = re.search(r'ExtResource\(\s*"?([^")\s]+)"?\s*\)', a.get("instance", "") or m.group("attrs"))
            current = SceneNode(
                name=a.get("name", ""), type=a.get("type", ""), parent=a.get("parent"),
                instance=info.resource_path(instance.group(1)) if instance and "instance=" in m.group("attrs") else None,
                script=None, line=lineno,
            )
            info.nodes.append(current)
        elif line.startswith("["):
            current = None
        elif current is not None and (m := SCRIPT_PROP_RE.match(line)):
            current.script = info.resource_path(m.group("id"))
    return info


def iter_scenes(roots: list[Path]) -> list[Path]:
    found: list[Path] = []
    for root in roots:
        if not root.exists():
            continue
        for path in sorted([*root.rglob("*.tscn"), *root.rglob("*.tres")]):
            rel_parts = path.relative_to(root).parts
            if any(p.startswith(".") for p in rel_parts):
                continue
            found.append(path)
    return found
