import io
import json
import os

import pytest

from ogk import godot
from ogk.findings import Finding, Report


def test_parse_version_and_template_dir():
    v = godot.parse_version("4.7.2.stable.official.ed1daf0bf")
    assert (v.major, v.minor, v.patch, v.status) == (4, 7, 2, "stable")
    assert v.template_dir_name == "4.7.2.stable"
    assert godot.parse_version("4.3.stable.official").template_dir_name == "4.3.stable"
    assert v.at_least("4.4") and not v.at_least("5.0")
    assert godot.parse_version("garbage") is None


def test_script_errors_extracts_message_and_location():
    out = "noise\nSCRIPT ERROR: Parse Error: boom\n          at: GDScript::reload (res://a.gd:3)\nmore\n"
    assert godot.script_errors(out) == [{"message": "Parse Error: boom", "where": "GDScript::reload (res://a.gd:3)"}]


def test_find_godot_env_override(tmp_path, monkeypatch):
    fake = tmp_path / "godot"
    fake.write_text("")
    monkeypatch.setenv(godot.ENV_VAR, str(fake))
    assert godot.find_godot() == fake
    monkeypatch.setenv(godot.ENV_VAR, str(tmp_path / "missing"))
    with pytest.raises(godot.GodotError):
        godot.find_godot()


def test_import_needed_when_sources_newer(tmp_path):
    cache = tmp_path / ".godot" / "global_script_class_cache.cfg"
    cache.parent.mkdir()
    cache.write_text("")
    script = tmp_path / "a.gd"
    script.write_text("")
    os.utime(cache, (1000, 1000))
    assert godot._newer_than(tmp_path, cache.stat().st_mtime)
    os.utime(script, (500, 500))
    assert not godot._newer_than(tmp_path, cache.stat().st_mtime)


def test_report_output_and_ok():
    report = Report("t", [Finding("GD001", "error", "m", "a.gd", 3, "h"), Finding("GD005", "warning", "w")])
    text = io.StringIO()
    report.print(False, text)
    assert "[ERROR] GD001 a.gd:3: m" in text.getvalue()
    assert "1 error, 1 warning, 0 infos" in text.getvalue()
    data = io.StringIO()
    report.print(True, data)
    assert json.loads(data.getvalue())["summary"] == {"error": 1, "warning": 1, "info": 0}
    assert not report.ok()
