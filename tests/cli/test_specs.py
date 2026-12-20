import json

from ogk.specs import validate

SCHEMA = {
    "type": "object",
    "required": ["id", "n"],
    "additionalProperties": False,
    "properties": {
        "id": {"type": "string", "pattern": "^[a-z]+$"},
        "n": {"type": "integer", "minimum": 1, "maximum": 3},
        "tags": {"type": "array", "minItems": 1, "items": {"type": "string", "enum": ["a", "b"]}},
        "ratio": {"type": ["number", "null"]},
    },
}


def test_valid_document():
    assert validate({"id": "ok", "n": 2, "tags": ["a"], "ratio": None}, SCHEMA) == []


def test_reports_each_violation():
    errors = validate({"id": "BAD", "n": 9, "tags": ["z"], "extra": 1}, SCHEMA)
    joined = "\n".join(errors)
    assert "does not match" in joined
    assert "maximum" in joined
    assert "not one of" in joined
    assert "unexpected property 'extra'" in joined


def test_missing_required_and_type_errors():
    errors = validate({"n": True}, SCHEMA)
    assert any("missing required 'id'" in e for e in errors)
    assert any("$.n: expected integer" in e for e in errors), "bool is not an integer"


def test_repo_specs_are_valid(repo):
    game_schema = json.loads((repo / "addons/opengamekit/schemas/game_spec.schema.json").read_text())
    mech_schema = json.loads((repo / "addons/opengamekit/schemas/mechanic_spec.schema.json").read_text())
    spec_path = repo / "examples/foldback/design/game.json"
    spec = json.loads(spec_path.read_text())
    assert validate(spec, game_schema) == []
    for rel in spec["mechanics"]:
        assert validate(json.loads((spec_path.parent / rel).read_text()), mech_schema) == [], rel
