import json

from ogk.commands.validate import validate_project
from ogk.project import find_project

MANIFEST = {"validate": {"roots": ["addons", "game"], "framework_root": "addons/opengamekit", "max_file_lines": 20}}


def rules(report):
    return sorted({f.rule for f in report.findings})


def test_clean_project_passes(make_project):
    make_project({
        "addons/opengamekit/core/a.gd": "class_name OGKA\nextends RefCounted\n\nvar x: int = 1\n\n\nfunc f(v: int) -> int:\n\treturn v\n",
        "game/main.gd": "extends Node\n\n\nfunc _ready() -> void:\n\tOGKA.new()\n",
    }, MANIFEST)
    report = validate_project(find_project())
    assert report.findings == []
    assert report.ok()


def test_typing_rules(make_project):
    make_project({"game/bad.gd": "extends Node\nvar loose = 1\n\n\nfunc f(a):\n\tpass\n"}, MANIFEST)
    assert rules(validate_project(find_project())) == ["GD001", "GD002", "GD003"]


def test_framework_may_not_reference_game_code(make_project):
    make_project({
        "game/player.gd": "class_name GamePlayer\nextends Node\n",
        "addons/opengamekit/core/leak.gd": 'extends Node\n\n\nfunc f() -> void:\n\tvar p := GamePlayer.new()\n\tload("res://game/player.gd")\n',
    }, MANIFEST)
    found = [f for f in validate_project(find_project()).findings if f.rule == "ARCH001"]
    assert len(found) == 2


def test_print_todo_and_length_warnings(make_project):
    body = "extends Node\n\n\nfunc f() -> void:\n\tprint(1)  # TODO fix\n" + "\n" * 30
    make_project({"addons/opengamekit/core/noisy.gd": body}, MANIFEST)
    report = validate_project(find_project())
    assert rules(report) == ["GD004", "GD005", "GD006"]
    assert report.ok() and not report.ok(strict=True)


def test_todo_with_issue_link_is_fine(make_project):
    make_project({"game/a.gd": "extends Node\n# TODO(#12): later\n"}, MANIFEST)
    assert validate_project(find_project()).findings == []


def test_missing_references_and_duplicates(make_project):
    make_project({
        "project.godot": '[application]\nrun/main_scene="res://missing.tscn"\n\n[autoload]\nX="*res://nope.gd"\n',
        "game/a.gd": "class_name Dup\nextends Node\n",
        "game/b.gd": 'class_name Dup\nextends Node\nconst S := preload("res://gone.gd")\n',
        "game/s.tscn": '[gd_scene format=3]\n\n[ext_resource type="Script" path="res://ghost.gd" id="1"]\n\n[node name="S" type="Node"]\n',
    }, MANIFEST)
    assert rules(validate_project(find_project())) == ["ARCH002", "ARCH003", "PROJ001", "PROJ002"]


def test_spec_cross_checks(make_project):
    spec = {
        "spec_version": 1, "id": "g", "title": "G", "pitch": "A pitch long enough.", "status": "experimental",
        "controls": {"scheme": "one_finger", "actions": [{"gesture": "tap", "effect": "x"}]},
        "session": {"min_seconds": 1, "max_seconds": 2, "restart": "instant"},
        "core_loop": ["x"], "mechanics": ["m.json"], "systems_used": ["Missing"],
        "monetization": {"ads": "none", "iap": "none", "energy_system": False, "pay_to_win": False},
    }
    mech = {
        "spec_version": 1, "id": "m", "name": "M", "status": "planned", "summary": "Does m.",
        "trigger": {"input": "tap"}, "rules": ["Rule one."],
        "parameters": [{"name": "p", "type": "int", "source": "Tuning.nope"}],
        "events": [], "implementation": ["res://game/none.gd"], "tests": [],
    }
    make_project({
        "game/design/game.json": json.dumps(spec),
        "game/design/m.json": json.dumps(mech),
        "game/tuning.gd": "class_name Tuning\nextends Resource\n@export var speed: float = 1.0\n",
    }, {**MANIFEST, "games": [{"id": "g", "path": "game", "spec": "game/design/game.json"}]})
    assert rules(validate_project(find_project())) == ["SPEC002", "SPEC003", "SPEC004"]


def test_schema_violation(make_project):
    make_project({"game/design/game.json": json.dumps({"id": "BAD"})},
                 {**MANIFEST, "games": [{"id": "g", "path": "game", "spec": "game/design/game.json"}]})
    assert "SPEC001" in rules(validate_project(find_project()))


def test_repo_validates_cleanly(repo, monkeypatch):
    monkeypatch.chdir(repo)
    report = validate_project(find_project())
    assert report.count("error") == 0, report.to_dict()["findings"]
