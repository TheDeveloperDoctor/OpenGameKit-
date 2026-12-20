import pytest

from ogk.cli import build_parser, main


def test_every_command_registered():
    text = build_parser().format_help()
    for cmd in ("init", "doctor", "context", "validate", "test", "benchmark", "build", "scaffold", "docs", "ai"):
        assert cmd in text


def test_version(capsys):
    with pytest.raises(SystemExit):
        main(["--version"])
    assert "ogk" in capsys.readouterr().out


def test_project_errors_exit_2(tmp_path, monkeypatch, capsys):
    monkeypatch.chdir(tmp_path)
    assert main(["validate"]) == 2
    assert "no project.godot" in capsys.readouterr().err


def test_ai_dry_run_sends_nothing(repo, monkeypatch, capsys):
    monkeypatch.chdir(repo)
    monkeypatch.delenv("OPENAI_API_KEY", raising=False)
    assert main(["ai", "ask", "What does FoldbackSim do?", "--dry-run"]) == 0
    out = capsys.readouterr().out
    assert "nothing was sent" in out and "FoldbackSim" in out
