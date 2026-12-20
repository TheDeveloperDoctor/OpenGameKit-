# Mechanic spec format

Source of truth: `addons/opengamekit/schemas/mechanic_spec.schema.json` (JSON Schema 2020-12).
`ogk validate` checks it. `additionalProperties` is `false`, so unknown keys are SPEC001 errors.

## Required fields

| Field | Type / constraint | Notes |
|---|---|---|
| `spec_version` | integer, enum `[1]` | always `1` |
| `id` | string, `^[a-z][a-z0-9_]*$` | matches the file name, e.g. `shift_arrows` |
| `name` | string, min 1 char | display name |
| `status` | `planned` \| `experimental` \| `implemented` | scaffold starts at `experimental` |
| `summary` | string, min 5 chars | one sentence, shown by `ogk context` |
| `trigger` | object, requires `input` | `input`: `tap`, `swipe`, `hold`, `release`, `automatic`, `collision`, `timer`; optional `condition` string |
| `rules` | array, at least 1 string of 5+ chars | each one testable sentence |
| `parameters` | array of objects | each requires `name`, `type` (`int`/`float`/`bool`/`string`); optional `source`, `description` |
| `events` | array of strings | signal names and/or `OGK.events` names |
| `implementation` | array of `res://` paths | must exist (SPEC002) |
| `tests` | array of `res://` paths | must exist (SPEC002) |

Optional top-level key: `$schema` (a relative path to the schema file; the FOLDBACK specs use it for editor support).

## Extra checks beyond the schema (in `tools/ogk_cli/ogk/commands/validate.py`)
- **SPEC002:** every `implementation` and `tests` path exists. Every `mechanics` entry in `game.json` points at an existing file.
- **SPEC004:** `parameters[].source` must match `^[A-Z]\w*\.\w+$` and name a real member variable of a class known to the scanner, e.g. `FoldbackTuning.combo_timeout`.
- **SPEC003** applies to the game spec: each `systems_used` entry must be an existing `class_name`.

## Template
```json
{
  "$schema": "../../../../addons/opengamekit/schemas/mechanic_spec.schema.json",
  "spec_version": 1,
  "id": "example_rule",
  "name": "Example rule",
  "status": "planned",
  "summary": "What the mechanic does in one sentence.",
  "trigger": {"input": "tap", "condition": "when it applies"},
  "rules": ["Observable rule one", "Observable rule two"],
  "parameters": [{"name": "some_value", "type": "float", "source": "FoldbackTuning.some_value", "description": "unit and range"}],
  "events": ["signal_name"],
  "implementation": ["res://examples/foldback/scripts/sim/foldback_sim.gd"],
  "tests": ["res://tests/godot/foldback/test_foldback_sim.gd"]
}
```
`FoldbackTuning.some_value` does not exist. Add the `@export` to `examples/foldback/scripts/sim/foldback_tuning.gd` and its value to `data/default_tuning.tres` before validating, or SPEC004 fails.

## Game spec links
`examples/foldback/design/game.json` follows `game_spec.schema.json`. Its `mechanics` array lists mechanic files relative to `design/`. `ogk scaffold mechanic` appends to it automatically. Keep its free-text `difficulty`, `scoring` and `acceptance` entries consistent with the mechanics.

## Optional AI helper
`python3 scripts/ogk.py ai spec "<description>" --dry-run` shows the prompt and a cost estimate. Without `--dry-run` it needs `OPENAI_API_KEY`. Treat the output as a draft and validate it.
