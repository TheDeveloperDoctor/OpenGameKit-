import json

import pytest

from ogk.commands.init import create_project
from ogk.commands.scaffold import scaffold_mechanic, scaffold_scene
from ogk.commands.validate import validate_project
from ogk.project import find_project
from ogk.templating import TemplateError, check_name, pascal, render


def test_render_and_missing_placeholder():
    assert render("a {{x}} $Node", {"x": "1"}) == "a 1 $Node"
    with pytest.raises(TemplateError):
        render("{{y}}", {})


def test_name_helpers():
    assert pascal("double_jump") == "DoubleJump"
    assert check_name("ok_1") == "ok_1"
    with pytest.raises(TemplateError):
        check_name("Bad-Name")


def test_init_creates_valid_project(tmp_path, monkeypatch):
    dest = tmp_path / "tap_rush"
    create_project(dest, "tap_rush", "Tap Rush", with_skills=False)
    for rel in ("project.godot", "ogk.json", ".gitignore", "AGENTS.md", "game/main.gd", "game/rules.gd",
                "game/design/game.json", "tests/godot/test_rules.gd", "addons/opengamekit/plugin.cfg"):
        assert (dest / rel).is_file(), rel
    assert "class_name TapRushRules" in (dest / "game/rules.gd").read_text()
    assert not list(dest.rglob("*.tmpl"))
    monkeypatch.chdir(dest)
    assert validate_project(find_project()).count("error") == 0


def test_init_refuses_non_empty_dir(tmp_path):
    (tmp_path / "x").mkdir()
    (tmp_path / "x" / "f").write_text("")
    with pytest.raises(TemplateError, match="not empty"):
        create_project(tmp_path / "x", "x", "X", with_skills=False)


def test_scaffold_mechanic_registers_in_spec(tmp_path, monkeypatch):
    dest = tmp_path / "g"
    create_project(dest, "g", "G", with_skills=False)
    monkeypatch.chdir(dest)
    project = find_project()
    created = scaffold_mechanic(project, "double_tap", None, "Two taps.")
    assert [p.name for p in created] == ["double_tap.json", "double_tap.gd", "test_double_tap.gd"]
    spec = json.loads((dest / "game/design/game.json").read_text())
    assert spec["mechanics"] == ["mechanics/double_tap.json"]
    assert "class_name GDoubleTap" in (dest / "game/scripts/mechanics/double_tap.gd").read_text()
    assert validate_project(project).count("error") == 0
    with pytest.raises(TemplateError, match="already exists"):
        scaffold_mechanic(project, "double_tap", None, "")


def test_scaffold_scene(tmp_path, monkeypatch):
    dest = tmp_path / "g"
    create_project(dest, "g", "G", with_skills=False)
    monkeypatch.chdir(dest)
    created = scaffold_scene(find_project(), "shop", None, "Control")
    tscn = (dest / "game/scenes/shop.tscn").read_text()
    assert 'type="Control"' in tscn and "res://game/scripts/shop.gd" in tscn
    assert len(created) == 2
