from ogk.commands.benchmark import compare
from ogk.commands.build import read_presets
from ogk.commands.context import build_context, render_markdown
from ogk.commands.docs import bbcode_to_md
from ogk.project import find_project


def test_read_presets(tmp_path):
    cfg = tmp_path / "export_presets.cfg"
    cfg.write_text('[preset.0]\n\nname="Web"\nplatform="Web"\nexport_path="build/web/index.html"\n\n[preset.0.options]\n\nhtml/x=true\n')
    assert read_presets(cfg) == [{"name": "Web", "platform": "Web", "export_path": "build/web/index.html"}]
    assert read_presets(tmp_path / "missing.cfg") == []


def test_benchmark_compare_flags_regressions_only():
    base = {"game_scene": {"p50_ms": 1.0, "p95_ms": 2.0, "p99_ms": 3.0}}
    cur = {"game_scene": {"p50_ms": 1.05, "p95_ms": 2.6, "p99_ms": 2.0}}
    regressions = compare(cur, base, 15.0)
    assert [r["metric"] for r in regressions] == ["game_scene.p95_ms"]
    assert regressions[0]["change_pct"] == 30.0


def test_bbcode_conversion():
    text = "Use [method foo] on [OGKHealth].\n[codeblock]\nvar x := 1\n[/codeblock]"
    md = bbcode_to_md(text)
    assert "`foo`" in md and "`OGKHealth`" in md and "```gdscript" in md


def test_context_on_repo(repo, monkeypatch):
    monkeypatch.chdir(repo)
    data = build_context(find_project())
    classes = {c["class"] for c in data["classes"]}
    assert {"OGKEventBus", "FoldbackSim", "OGKTestCase"} <= classes
    assert data["games"][0]["id"] == "foldback"
    assert any(t["file"].endswith("test_foldback_sim.gd") for t in data["tests"])
    md = render_markdown(data)
    assert "## Classes" in md and "FoldbackSim" in md
