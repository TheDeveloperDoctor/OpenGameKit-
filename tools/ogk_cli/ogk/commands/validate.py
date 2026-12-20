"""ogk validate: static architecture, typing and spec checks with structured output.

Rules (stable IDs so agents can look them up in docs/validation-rules.md):
  GD001 function without return type      GD002 untyped parameter
  GD003 untyped member variable           GD004 print() in framework code
  GD005 file longer than max_file_lines   GD006 TODO without issue link
  ARCH001 framework depends on game code  ARCH002 missing res:// reference
  ARCH003 duplicate class_name            PROJ001 missing main scene
  PROJ002 missing autoload script         SPEC001 spec schema violation
  SPEC002 spec references missing file    SPEC003 spec names unknown class
  SPEC004 tuning parameter source unknown GODOT001 Godot failed to compile a script
"""

from __future__ import annotations

import argparse
import fnmatch
import json
import re
import tempfile
from pathlib import Path
from typing import Callable, Iterator

from ogk import godot
from ogk.findings import Finding, Report
from ogk.gdscan import ScriptInfo, iter_scripts, scan_file
from ogk.project import Project, autoloads, find_project, parse_godot_project
from ogk.scenes import iter_scenes, scan_scene
from ogk.specs import GAME_SCHEMA, MECHANIC_SCHEMA, load_json, load_schema, validate as schema_validate

TODO_RE = re.compile(r"#.*\b(TODO|FIXME)\b(?!.*(https?://|#\d+))")
PRINT_RE = re.compile(r"^\s*print(_rich|raw)?\(")
SCRIPT_CHECKER = "res://addons/opengamekit/testing/script_checker.tscn"
GODOT_CHECK_TIMEOUT_S = 300

ScriptRule = Callable[[Project, ScriptInfo, list[str], dict], Iterator[Finding]]


def register(sub: argparse._SubParsersAction) -> None:
    p = sub.add_parser("validate", help="static checks: typing, architecture layering, scene refs, design specs")
    p.add_argument("--json", action="store_true", help="machine-readable output for AI agents")
    p.add_argument("--strict", action="store_true", help="fail on warnings too")
    p.add_argument("--godot", action="store_true", help="also compile every script with Godot (slower, authoritative)")
    p.set_defaults(handler=run)


def run(args: argparse.Namespace) -> int:
    project = find_project()
    report = validate_project(project, with_godot=args.godot)
    report.print(args.json)
    return 0 if report.ok(args.strict) else 1


def validate_project(project: Project, with_godot: bool = False) -> Report:
    cfg = project.section("validate")
    roots = [project.root / r for r in cfg["roots"]]
    ignore: list[str] = cfg.get("ignore", [])
    scripts = [scan_file(p) for p in iter_scripts(roots) if not _ignored(project, p, ignore)]
    ctx = {"cfg": cfg, "classes": _class_index(project, scripts)}
    report = Report("ogk validate", data={"scripts": len(scripts)})
    for info in scripts:
        lines = info.path.read_text(encoding="utf-8").splitlines()
        for rule in SCRIPT_RULES:
            report.extend(f for f in rule(project, info, lines, ctx) if not info.ignored(f.line, f.rule))
    report.extend(_duplicate_classes(project, scripts))
    report.extend(_scene_refs(project, roots, ignore))
    report.extend(_project_settings(project))
    report.extend(_specs(project, ctx["classes"]))
    if with_godot:
        report.extend(_godot_compile(project, cfg["roots"]))
    return report


def _ignored(project: Project, path: Path, patterns: list[str]) -> bool:
    rel = path.relative_to(project.root).as_posix()
    return any(fnmatch.fnmatch(rel, pat) for pat in patterns)


def _rel(project: Project, path: Path) -> str:
    return path.relative_to(project.root).as_posix()


def _class_index(project: Project, scripts: list[ScriptInfo]) -> dict[str, ScriptInfo]:
    return {s.class_name: s for s in scripts if s.class_name}


def rule_typed_functions(project: Project, info: ScriptInfo, _lines: list[str], _ctx: dict) -> Iterator[Finding]:
    for func in info.funcs:
        if func.returns is None:
            yield Finding("GD001", "error", f"func {func.name}() has no return type", _rel(project, info.path), func.line,
                          "add `-> void` or the returned type")
        for param in func.params:
            if not param.typed:
                yield Finding("GD002", "error", f"parameter '{param.name}' of {func.name}() is untyped",
                              _rel(project, info.path), func.line, "use `name: Type` or `name := default`")


def rule_typed_members(project: Project, info: ScriptInfo, _lines: list[str], _ctx: dict) -> Iterator[Finding]:
    for var in info.vars:
        if var.member and not var.typed:
            yield Finding("GD003", "error", f"member variable '{var.name}' is untyped", _rel(project, info.path), var.line,
                          "declare `var name: Type = value` or `var name := value`")


def rule_framework_print(project: Project, info: ScriptInfo, lines: list[str], ctx: dict) -> Iterator[Finding]:
    if not _in_framework(project, info.path, ctx):
        return
    for i, line in enumerate(lines, start=1):
        if PRINT_RE.match(line):
            yield Finding("GD004", "warning", "print() in framework code", _rel(project, info.path), i,
                          "use push_warning()/push_error(), or `# ogk-ignore: GD004` for intentional CLI output")


def rule_file_length(project: Project, info: ScriptInfo, _lines: list[str], ctx: dict) -> Iterator[Finding]:
    limit = int(ctx["cfg"].get("max_file_lines", 300))
    if info.line_count > limit:
        yield Finding("GD005", "warning", f"{info.line_count} lines (limit {limit})", _rel(project, info.path), 1,
                      "split by responsibility; long files are harder for humans and agents to change safely")


def rule_todo(project: Project, info: ScriptInfo, lines: list[str], _ctx: dict) -> Iterator[Finding]:
    for i, line in enumerate(lines, start=1):
        if TODO_RE.search(line):
            yield Finding("GD006", "warning", "TODO/FIXME without an issue link", _rel(project, info.path), i,
                          "link an issue (e.g. `# TODO(#42): ...`) or remove it")


def rule_framework_layering(project: Project, info: ScriptInfo, lines: list[str], ctx: dict) -> Iterator[Finding]:
    if not _in_framework(project, info.path, ctx):
        return
    framework_res = "res://" + ctx["cfg"]["framework_root"].rstrip("/") + "/"
    for lineno, res in info.res_paths:
        if not res.startswith(framework_res):
            yield Finding("ARCH001", "error", f"framework references {res}", _rel(project, info.path), lineno,
                          "framework code must not depend on game code; invert the dependency (signal/event/config)")
    outside = [name for name, s in ctx["classes"].items() if not _in_framework(project, s.path, ctx)]
    if not outside:
        return
    pattern = re.compile(r"\b(" + "|".join(map(re.escape, outside)) + r")\b")
    for i, line in enumerate(lines, start=1):
        code = line.split("#", 1)[0]
        if (m := pattern.search(code)):
            yield Finding("ARCH001", "error", f"framework uses game class {m.group(1)}", _rel(project, info.path), i,
                          "move the shared logic into the framework or pass it in")


def rule_res_paths(project: Project, info: ScriptInfo, _lines: list[str], _ctx: dict) -> Iterator[Finding]:
    for lineno, res in info.res_paths:
        if "%" in res or "{" in res:
            continue
        if not project.path(res).exists():
            yield Finding("ARCH002", "error", f"missing file {res}", _rel(project, info.path), lineno)


SCRIPT_RULES: tuple[ScriptRule, ...] = (
    rule_typed_functions, rule_typed_members, rule_framework_print, rule_file_length,
    rule_todo, rule_framework_layering, rule_res_paths,
)


def _in_framework(project: Project, path: Path, ctx: dict) -> bool:
    framework = (project.root / ctx["cfg"]["framework_root"]).resolve()
    return framework in path.resolve().parents


def _duplicate_classes(project: Project, scripts: list[ScriptInfo]) -> Iterator[Finding]:
    seen: dict[str, ScriptInfo] = {}
    for s in scripts:
        if not s.class_name:
            continue
        if s.class_name in seen:
            yield Finding("ARCH003", "error", f"class_name {s.class_name} also declared in {_rel(project, seen[s.class_name].path)}",
                          _rel(project, s.path), 1)
        seen[s.class_name] = s


def _scene_refs(project: Project, roots: list[Path], ignore: list[str]) -> Iterator[Finding]:
    for path in iter_scenes(roots):
        if _ignored(project, path, ignore):
            continue
        for res in scan_scene(path).resources:
            if res.path.startswith("res://") and not project.path(res.path).exists():
                yield Finding("ARCH002", "error", f"missing {res.type or 'resource'} {res.path}", _rel(project, path), res.line)


def _project_settings(project: Project) -> Iterator[Finding]:
    settings = parse_godot_project(project.root / "project.godot")
    main = settings.get("application", {}).get("run/main_scene", "")
    if main and not main.startswith("uid://") and not project.path(main).exists():
        yield Finding("PROJ001", "error", f"main scene {main} does not exist", "project.godot")
    for name, path in autoloads(project).items():
        if path.startswith("res://") and not project.path(path).exists():
            yield Finding("PROJ002", "error", f"autoload {name} points to missing {path}", "project.godot")


def _specs(project: Project, classes: dict[str, ScriptInfo]) -> Iterator[Finding]:
    schema_root = project.root if (project.root / "addons/opengamekit/schemas").is_dir() else None
    if schema_root is None:
        return
    game_schema = load_schema(schema_root, GAME_SCHEMA)
    mechanic_schema = load_schema(schema_root, MECHANIC_SCHEMA)
    for game in project.games():
        spec_path = project.path(game.get("spec", ""))
        if not spec_path.is_file():
            yield Finding("SPEC002", "error", f"game spec {game.get('spec')} not found", "ogk.json")
            continue
        yield from _check_spec(project, spec_path, game_schema, classes)
        spec = _safe_json(spec_path)
        for rel in spec.get("mechanics", []) if isinstance(spec, dict) else []:
            mech_path = spec_path.parent / rel
            if not mech_path.is_file():
                yield Finding("SPEC002", "error", f"mechanic spec {rel} not found", _rel(project, spec_path))
                continue
            yield from _check_spec(project, mech_path, mechanic_schema, classes)


def _safe_json(path: Path) -> object:
    try:
        return load_json(path)
    except json.JSONDecodeError:
        return {}


def _check_spec(project: Project, path: Path, schema: dict, classes: dict[str, ScriptInfo]) -> Iterator[Finding]:
    rel = _rel(project, path)
    try:
        spec = load_json(path)
    except json.JSONDecodeError as exc:
        yield Finding("SPEC001", "error", f"invalid JSON: {exc}", rel, exc.lineno)
        return
    for err in schema_validate(spec, schema):
        yield Finding("SPEC001", "error", err, rel)
    if not isinstance(spec, dict):
        return
    for key in ("implementation", "tests"):
        for res in spec.get(key, []):
            if isinstance(res, str) and not project.path(res).exists():
                yield Finding("SPEC002", "error", f"{key} file {res} does not exist", rel)
    for key in ("scenes",):
        for res in (spec.get(key) or {}).values():
            if isinstance(res, str) and not project.path(res).exists():
                yield Finding("SPEC002", "error", f"scene {res} does not exist", rel)
    if isinstance(spec.get("tuning"), str) and not project.path(spec["tuning"]).exists():
        yield Finding("SPEC002", "error", f"tuning resource {spec['tuning']} does not exist", rel)
    for name in spec.get("systems_used", []):
        if name not in classes:
            yield Finding("SPEC003", "error", f"systems_used names unknown class {name}", rel)
    for param in spec.get("parameters", []):
        source = param.get("source", "") if isinstance(param, dict) else ""
        if "." not in source:
            continue
        cls, member = source.split(".", 1)
        info = classes.get(cls)
        if info is None or member not in {v.name for v in info.vars}:
            yield Finding("SPEC004", "error", f"parameter source {source} not found", rel,
                          hint="point `source` at an existing Class.member so balance changes stay traceable")


def _godot_compile(project: Project, roots: list[str]) -> Iterator[Finding]:
    binary = godot.find_godot()
    godot.ensure_imported(binary, project.root)
    with tempfile.TemporaryDirectory() as tmp:
        report_path = Path(tmp) / "check.json"
        args = [SCRIPT_CHECKER, "--", f"--report={report_path}"] + [f"--root=res://{r}" for r in roots if (project.root / r).is_dir()]
        result = godot.run(binary, project.root, args, GODOT_CHECK_TIMEOUT_S)
        output = result.stdout + result.stderr
        failed = json.loads(report_path.read_text())["failed"] if report_path.is_file() else []
    for err in godot.script_errors(output):
        yield Finding("GODOT001", "error", err["message"], err["where"].split(" ", 1)[-1].strip("()"))
    for res in failed:
        yield Finding("GODOT001", "error", "script failed to compile", res)
