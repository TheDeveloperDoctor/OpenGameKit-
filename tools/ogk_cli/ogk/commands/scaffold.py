"""ogk scaffold: generate a mechanic (spec + logic class + test) or a scene (tscn + script)."""

from __future__ import annotations

import argparse
import json
import os
from pathlib import Path

from ogk.project import Project, find_project
from ogk.templating import TemplateError, check_name, pascal, render_file, templates_dir, title

SCENE_ROOT_TYPES = ("Node", "Node2D", "Node3D", "Control", "CanvasLayer")


def register(sub: argparse._SubParsersAction) -> None:
    p = sub.add_parser("scaffold", help="generate a mechanic or scene with tests and spec entries")
    kinds = p.add_subparsers(dest="kind", required=True, metavar="<kind>")
    m = kinds.add_parser("mechanic", help="spec JSON + pure-logic class + test, registered in the game spec")
    m.add_argument("name", help="snake_case mechanic id, e.g. double_jump")
    m.add_argument("--game", help="game id from ogk.json (default: first game)")
    m.add_argument("--summary", default="", help="one-sentence description")
    m.set_defaults(handler=run_mechanic)
    s = kinds.add_parser("scene", help="scene file + thin script")
    s.add_argument("name", help="snake_case scene name, e.g. shop_screen")
    s.add_argument("--game", help="game id from ogk.json (default: first game)")
    s.add_argument("--root", choices=SCENE_ROOT_TYPES, default="Node2D")
    s.set_defaults(handler=run_scene)


def run_mechanic(args: argparse.Namespace) -> int:
    project = find_project()
    try:
        created = scaffold_mechanic(project, check_name(args.name), args.game, args.summary)
    except TemplateError as exc:
        print(f"ogk: {exc}")
        return 2
    for path in created:
        print(f"created {path.relative_to(project.root)}")
    print("next: describe the rules in the spec, implement them, replace the pending test, run `ogk test`")
    return 0


def run_scene(args: argparse.Namespace) -> int:
    project = find_project()
    try:
        created = scaffold_scene(project, check_name(args.name), args.game, args.root)
    except TemplateError as exc:
        print(f"ogk: {exc}")
        return 2
    for path in created:
        print(f"created {path.relative_to(project.root)}")
    return 0


def scaffold_mechanic(project: Project, name: str, game_id: str | None, summary: str) -> list[Path]:
    game = project.game(game_id)
    game_dir = project.path(game["path"])
    spec_path = project.path(game["spec"])
    class_name = pascal(game["id"]) + pascal(name)
    script = game_dir / "scripts" / "mechanics" / f"{name}.gd"
    test = project.root / "tests" / "godot" / game["id"] / f"test_{name}.gd"
    mech_spec = spec_path.parent / "mechanics" / f"{name}.json"
    schema = project.root / "addons" / "opengamekit" / "schemas" / "mechanic_spec.schema.json"
    for path in (script, test, mech_spec):
        if path.exists():
            raise TemplateError(f"{path.relative_to(project.root)} already exists")
    values = {
        "id": name,
        "title": title(name),
        "class_name": class_name,
        "summary": summary or f"{title(name)} mechanic.",
        "script_res": _res(project, script),
        "test_res": _res(project, test),
        "spec_res": _res(project, mech_spec),
        "schema_rel": Path(os.path.relpath(schema, mech_spec.parent)).as_posix(),
    }
    t = templates_dir() / "mechanic"
    created = [
        render_file(t / "mechanic.json.tmpl", mech_spec, values),
        render_file(t / "mechanic.gd.tmpl", script, values),
        render_file(t / "test_mechanic.gd.tmpl", test, values),
    ]
    _register_in_game_spec(spec_path, mech_spec, class_name)
    return created


def scaffold_scene(project: Project, name: str, game_id: str | None, root_type: str) -> list[Path]:
    game = project.game(game_id)
    game_dir = project.path(game["path"])
    scene = game_dir / "scenes" / f"{name}.tscn"
    script = game_dir / "scripts" / f"{name}.gd"
    values = {"title": title(name), "root_type": root_type, "node_name": pascal(name), "script_res": _res(project, script)}
    t = templates_dir() / "scene"
    return [render_file(t / "scene.gd.tmpl", script, values), render_file(t / "scene.tscn.tmpl", scene, values)]


def _res(project: Project, path: Path) -> str:
    return "res://" + path.relative_to(project.root).as_posix()


def _register_in_game_spec(spec_path: Path, mech_spec: Path, class_name: str) -> None:
    """Append the new mechanic to the game spec's `mechanics` list (keeps specs and code in sync)."""
    if not spec_path.is_file():
        return
    spec = json.loads(spec_path.read_text(encoding="utf-8"))
    rel = mech_spec.relative_to(spec_path.parent).as_posix()
    mechanics = spec.setdefault("mechanics", [])
    if rel not in mechanics:
        mechanics.append(rel)
    spec_path.write_text(json.dumps(spec, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
