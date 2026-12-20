import json

import pytest

from ogk.ai.budget import BudgetExceeded, Ledger, Usage, cost_usd, estimate_tokens, worst_case_cost
from ogk.ai.client import AIRequestError, ResponsesClient, parse_response
from ogk.ai.config import AIConfig, AIConfigError, api_key, load_config
from ogk.ai.prompts import TASKS, build_input
from ogk.commands.ai import _check_spec, _codex_usage

PRICE = {"input": 1.0, "cached_input": 0.1, "output": 5.0}


def response(text="hi", status="completed"):
    return {
        "id": "resp_1", "model": "gpt-6.1-terra", "status": status,
        "output": [
            {"type": "reasoning", "summary": []},
            {"type": "message", "content": [{"type": "output_text", "text": text}]},
        ],
        "usage": {"input_tokens": 1000, "input_tokens_details": {"cached_tokens": 200}, "output_tokens": 100},
    }


def test_cost_counts_cached_tokens_at_cached_price():
    usage = Usage(1_000_000, 200_000, 100_000)
    assert cost_usd(usage, PRICE) == pytest.approx(0.8 + 0.02 + 0.5)


def test_worst_case_uses_full_output_allowance():
    config = AIConfig(model="m", max_output_tokens=1000, pricing={"m": PRICE})
    assert worst_case_cost("x" * 4000, config) == pytest.approx((1000 * 1.0 + 1000 * 5.0) / 1_000_000)
    assert estimate_tokens("") == 1


def test_ledger_enforces_limits(tmp_path):
    config = AIConfig(monthly_budget_usd=1.0, per_request_max_usd=0.5)
    ledger = Ledger(tmp_path)
    ledger.check(0.4, config)
    with pytest.raises(BudgetExceeded, match="per_request_max_usd"):
        ledger.check(0.6, config)
    ledger.record("ai ask", "m", Usage(1, 0, 1), 0.8)
    assert ledger.month_spend() == pytest.approx(0.8)
    with pytest.raises(BudgetExceeded, match="monthly budget"):
        ledger.check(0.3, config)


def test_config_rejects_keys_and_unknown_settings(tmp_path):
    (tmp_path / ".ogk").mkdir()
    cfg = tmp_path / ".ogk" / "ai.json"
    cfg.write_text(json.dumps({"api_key": "sk-abcdefghijklmnopqrstuvwxyz"}))
    with pytest.raises(AIConfigError, match="API key"):
        load_config(tmp_path)
    cfg.write_text(json.dumps({"colour": "red"}))
    with pytest.raises(AIConfigError, match="unknown AI setting"):
        load_config(tmp_path)


def test_config_overrides_and_pricing_merge(tmp_path):
    (tmp_path / ".ogk").mkdir()
    (tmp_path / ".ogk" / "ai.json").write_text(json.dumps({"model": "custom", "pricing": {"custom": PRICE}}))
    config = load_config(tmp_path, {"max_output_tokens": 500, "model": None})
    assert config.model == "custom" and config.max_output_tokens == 500
    assert config.price() == PRICE
    assert "gpt-6.1-terra" in config.pricing
    with pytest.raises(AIConfigError, match="no pricing"):
        AIConfig(model="unknown").price()


def test_api_key_only_from_env(monkeypatch):
    monkeypatch.delenv("OPENAI_API_KEY", raising=False)
    with pytest.raises(AIConfigError):
        api_key()
    monkeypatch.setenv("OPENAI_API_KEY", "k")
    assert api_key() == "k"


def test_parse_response_finds_message_text_not_index_zero():
    result = parse_response(response("hello"))
    assert result.text == "hello"
    assert result.usage == Usage(1000, 200, 100)
    with pytest.raises(AIRequestError, match="incomplete"):
        parse_response({"status": "incomplete", "incomplete_details": {"reason": "max_output_tokens"}, "output": []})


def test_client_sends_documented_payload_and_retries():
    calls = []

    def transport(url, headers, body, timeout):
        calls.append((url, headers, json.loads(body)))
        return (429, b'{"error": {"message": "slow down"}}') if len(calls) == 1 else (200, json.dumps(response()).encode())

    config = AIConfig(model="gpt-6.1-terra", max_output_tokens=64, max_retries=2)
    sleeps = []
    result = ResponsesClient(config, "key", transport, sleeps.append).create("be brief", "question")
    assert result.text == "hi"
    assert len(calls) == 2 and len(sleeps) == 1
    url, headers, payload = calls[0]
    assert url == "https://api.openai.com/v1/responses"
    assert headers["Authorization"] == "Bearer key"
    assert payload == {"model": "gpt-6.1-terra", "instructions": "be brief", "input": "question", "max_output_tokens": 64}


def test_client_does_not_retry_client_errors():
    config = AIConfig(max_retries=3)
    calls = []

    def transport(*_args):
        calls.append(1)
        return 401, b'{"error": {"message": "bad key"}}'

    with pytest.raises(AIRequestError, match="401: bad key"):
        ResponsesClient(config, "k", transport, lambda _s: None).create("i", "p")
    assert len(calls) == 1


def test_build_input_truncates_context_but_keeps_request(tmp_path):
    f = tmp_path / "report.json"
    f.write_text('{"failed": 1}')
    text = build_input(TASKS["diagnose"], "C" * 10_000, "why?", f, 500)
    assert '{"failed": 1}' in text and "why?" in text and "context truncated" in text
    assert len(text) < 1000


def test_spec_check_and_codex_usage(capsys):
    assert json.loads(_check_spec('```json\n{"id": "x"}\n```', {"type": "object", "required": ["id"]})) == {"id": "x"}
    _check_spec("not json", {})
    assert "not valid JSON" in capsys.readouterr().out
    jsonl = "\n".join([
        json.dumps({"type": "turn.completed", "usage": {"input_tokens": 10, "cached_input_tokens": 4, "output_tokens": 3}}),
        "garbage",
        json.dumps({"type": "turn.completed", "usage": {"input_tokens": 5, "cached_input_tokens": 0, "output_tokens": 2}}),
    ])
    assert _codex_usage(jsonl) == Usage(15, 4, 5)


def test_status_reports_bad_config_instead_of_crashing(make_project, capsys):
    from ogk.cli import main
    root = make_project({})
    (root / ".ogk").mkdir()
    (root / ".ogk" / "ai.json").write_text('{"api_key": "sk-abcdefghijklmnopqrstuvwxyz"}')
    assert main(["ai", "status"]) == 2
    assert "API key" in capsys.readouterr().out
