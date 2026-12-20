"""Tiny {{placeholder}} templating over the repo's templates/ directory."""

from __future__ import annotations

import re
from pathlib import Path

from ogk.project import kit_root

PLACEHOLDER_RE = re.compile(r"\{\{(\w+)\}\}")
NAME_RE = re.compile(r"^[a-z][a-z0-9_]*$")


class TemplateError(Exception):
    pass


def templates_dir() -> Path:
    return kit_root() / "templates"


def render(text: str, values: dict[str, str]) -> str:
    def replace(match: re.Match[str]) -> str:
        key = match.group(1)
        if key not in values:
            raise TemplateError(f"template placeholder '{key}' has no value")
        return values[key]
    return PLACEHOLDER_RE.sub(replace, text)


def render_file(template: Path, dest: Path, values: dict[str, str], overwrite: bool = False) -> Path:
    if dest.exists() and not overwrite:
        raise TemplateError(f"{dest} already exists (refusing to overwrite)")
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_text(render(template.read_text(encoding="utf-8"), values), encoding="utf-8")
    return dest


def check_name(name: str) -> str:
    if not NAME_RE.match(name):
        raise TemplateError(f"'{name}' must be snake_case (lowercase letters, digits, underscores; starts with a letter)")
    return name


def pascal(name: str) -> str:
    return "".join(part.capitalize() for part in re.split(r"[_\-\s]+", name) if part)


def title(name: str) -> str:
    return " ".join(part.capitalize() for part in re.split(r"[_\-\s]+", name) if part)
