from pathlib import Path

import pytest

from ogk.project import ProjectError, autoloads, find_project, kit_root, parse_godot_project


def test_find_project_walks_up(make_project):
    root = make_project({"game/x.gd": "extends Node\n"})
    project = find_project(root / "game")
    assert project.root == root
    assert project.name == "Test"


def test_find_project_fails_without_project_godot(tmp_path):
    with pytest.raises(ProjectError, match="no project.godot"):
        find_project(tmp_path)


def test_manifest_sections_merge_defaults(make_project):
    make_project({}, manifest={"validate": {"max_file_lines": 50}})
    cfg = find_project().section("validate")
    assert cfg["max_file_lines"] == 50
    assert cfg["framework_root"] == "addons/opengamekit"


def test_invalid_manifest_raises(make_project):
    root = make_project({})
    (root / "ogk.json").write_text("{nope")
    with pytest.raises(ProjectError, match="invalid JSON"):
        find_project()


def test_game_lookup(make_project):
    make_project({}, manifest={"games": [{"id": "a", "path": "a", "spec": "a.json"}]})
    project = find_project()
    assert project.game(None)["id"] == "a"
    with pytest.raises(ProjectError, match="unknown game"):
        project.game("b")


def test_res_path_round_trip(make_project):
    root = make_project({})
    project = find_project()
    assert project.path("res://a/b.gd") == root / "a/b.gd"
    assert project.res(root / "a/b.gd") == "res://a/b.gd"


def test_parse_godot_project_and_autoloads(make_project):
    make_project({"project.godot": '[application]\nrun/main_scene="res://m.tscn"\n\n[autoload]\nOGK="*res://o.gd"\n'})
    project = find_project()
    assert parse_godot_project(project.root / "project.godot")["application"]["run/main_scene"] == "res://m.tscn"
    assert autoloads(project) == {"OGK": "res://o.gd"}


def test_kit_root_is_this_repo(repo):
    assert kit_root() == repo
