from pathlib import Path

from ogk.gdscan import first_paragraph, iter_scripts, scan_text

SOURCE = '''class_name Thing
extends RefCounted
## Short summary line
## continues here.
##
## Details.

signal hit(amount: int)

const LIMIT := 3

@export var speed: float = 1.0
var count := 0
var loose = 5


## Adds things.
func add(a: int, b = 2) -> int:
	var local = 1
	return a + b


func multi(
	first: int,
	second: String
) -> void:
	pass


static func make() -> Thing:
	return Thing.new()


func untyped():  # ogk-ignore: GD001
	pass


class Inner:
	var hidden = 1

	func inner_func():
		pass
'''


def scan():
    return scan_text(Path("thing.gd"), SOURCE)


def test_header_and_doc():
    info = scan()
    assert info.class_name == "Thing"
    assert info.extends == "RefCounted"
    assert info.summary() == "Short summary line continues here."
    assert info.signals == ["hit(amount: int)"]
    assert info.consts == ["LIMIT"]


def test_functions_params_and_returns():
    funcs = {f.name: f for f in scan().funcs}
    assert set(funcs) == {"add", "multi", "make", "untyped"}, "inner class functions are excluded"
    assert funcs["add"].returns == "int"
    assert [(p.name, p.typed) for p in funcs["add"].params] == [("a", True), ("b", False)]
    assert funcs["add"].doc == "Adds things."
    assert [p.name for p in funcs["multi"].params] == ["first", "second"]
    assert funcs["make"].static
    assert funcs["untyped"].returns is None


def test_member_vars_only():
    vars_ = {v.name: v for v in scan().vars}
    assert set(vars_) == {"speed", "count", "loose"}
    assert vars_["speed"].exported and vars_["speed"].declared_type == "float"
    assert vars_["count"].typed
    assert not vars_["loose"].typed


def test_ignore_comment():
    info = scan()
    line = next(f.line for f in info.funcs if f.name == "untyped")
    assert info.ignored(line, "GD001")
    assert not info.ignored(line, "GD002")


def test_file_level_ignore():
    info = scan_text(Path("x.gd"), "extends Node\n# ogk-ignore: GD004 (reason)\nfunc f() -> void:\n\tprint(1)\n")
    assert info.ignored(4, "GD004")


def test_res_paths_skip_comments():
    info = scan_text(Path("x.gd"), 'extends Node\n# "res://commented.gd"\nconst A := preload("res://a.gd")\n')
    assert info.res_paths == [(3, "res://a.gd")]


def test_first_paragraph():
    assert first_paragraph("a\nb\n\nc") == "a b"


def test_iter_scripts_honours_gdignore_and_hidden(tmp_path):
    (tmp_path / "keep").mkdir()
    (tmp_path / "keep/a.gd").write_text("")
    (tmp_path / "skip").mkdir()
    (tmp_path / "skip/.gdignore").write_text("")
    (tmp_path / "skip/b.gd").write_text("")
    (tmp_path / ".hidden").mkdir()
    (tmp_path / ".hidden/c.gd").write_text("")
    assert [p.name for p in iter_scripts([tmp_path])] == ["a.gd"]


def test_ignore_reason_without_parentheses():
    info = scan_text(Path("x.gd"), "extends Node\nvar a = 1  # ogk-ignore: GD003, GD006 prototype only\n")
    assert info.ignored(2, "GD003") and info.ignored(2, "GD006")
