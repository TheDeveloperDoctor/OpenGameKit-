"""ogk init: create a new Godot project wired to OpenGameKit, with a playable starter game."""

from __future__ import annotations

import argparse
import shutil
from pathlib import Path

from ogk.project import kit_root
from ogk.templating import TemplateError, check_name, pascal, render_file, templates_dir, title

COPY_IGNORE = shutil.ignore_patterns("*.uid", "__pycache__", ".godot")


def register(sub: argparse._SubParsersAction) -> None:
    p = sub.add_parser("init", help="create a new game project (addon, starter game, tests, specs, skills)")
    p.add_argument("path", type=Path, help="directory to create")
    p.add_argument("--id", help="snake_case game id (default: directory name)")
    p.add_argument("--title", help="display name (default: derived from id)")
    p.add_argument("--no-skills", action="store_true", help="do not copy .agents/skills")
    p.set_defaults(handler=run)


def run(args: argparse.Namespace) -> int:
    dest: Path = args.path.resolve()
    game_id = args.id or dest.name.lower().replace("-", "_").replace(" ", "_")
    try:
        check_name(game_id)
        create_project(dest, game_id, args.title or title(game_id), with_skills=not args.no_skills)
    except TemplateError as exc:
        print(f"ogk: {exc}")
        return 2
    print(f"created {dest}\nnext:\n  cd {dest}\n  ogk test        # imports the project and runs the starter tests\n  godot --path .  # play")
    return 0


def create_project(dest: Path, game_id: str, display_title: str, with_skills: bool = True) -> None:
    if dest.exists() and any(dest.iterdir()):
        raise TemplateError(f"{dest} exists and is not empty")
    kit = kit_root()
    values = {"id": game_id, "title": display_title, "pascal": pascal(game_id)}
    t = templates_dir() / "new_game"
    for template in sorted(t.rglob("*.tmpl")):
        rel = template.relative_to(t).as_posix()[: -len(".tmpl")]
        rel = ".gitignore" if rel == "gitignore" else rel
        render_file(template, dest / rel, values)
    shutil.copytree(kit / "addons" / "opengamekit", dest / "addons" / "opengamekit", ignore=COPY_IGNORE)
    if with_skills and (kit / ".agents" / "skills").is_dir():
        shutil.copytree(kit / ".agents" / "skills", dest / ".agents" / "skills", ignore=COPY_IGNORE)
