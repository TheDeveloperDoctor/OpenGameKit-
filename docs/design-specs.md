# Design specs

OpenGameKit keeps the game design in small JSON files next to the code. They are short enough for a
person to read, and structured enough that `ogk validate` can check them against the code and an AI
agent can use them as a source of truth.

There are two kinds:

- **Game spec**: one per game, for example `examples/foldback/design/game.json`. It covers the
  pitch, controls, session length, core loop, mechanics, framework systems, monetisation and
  accessibility.
- **Mechanic spec**: one per mechanic, for example `examples/foldback/design/mechanics/fold.json`.
  It covers testable rules, tunable parameters traced to code, events, the implementation files and
  the test files.

The schemas are in `addons/opengamekit/schemas/`. Add a `$schema` key pointing at the schema file
(as FOLDBACK does) and editors such as VS Code will offer completion and checking as you type.

## Where specs are registered

`ogk.json` names each game's spec:

```json
"games": [{"id": "foldback", "path": "examples/foldback", "spec": "examples/foldback/design/game.json"}]
```

The game spec lists its mechanic specs in `mechanics`, with paths relative to the game spec.
`ogk scaffold mechanic` adds new entries for you.

## Game spec format

Source: `addons/opengamekit/schemas/game_spec.schema.json`. Keys not listed below are rejected.

| Key | Required | Type and allowed values |
|---|---|---|
| `spec_version` | yes | `1` |
| `id` | yes | snake_case string |
| `title` | yes | non-empty string |
| `pitch` | yes | string, at least 10 characters |
| `status` | yes | `planned`, `experimental` or `implemented` |
| `platforms` | no | list of `android`, `ios`, `web`, `windows`, `macos`, `linux` |
| `controls` | yes | `{scheme, actions}`. `scheme` is one of `one_finger`, `touch`, `keyboard`, `gamepad`, `mixed`. `actions` is a list (at least one) of `{gesture, effect}` |
| `session` | yes | `{min_seconds, max_seconds, restart}`. `restart` is one of `instant`, `menu`, `checkpoint` |
| `core_loop` | yes | list of strings (at least one) |
| `mechanics` | yes | list of paths ending in `.json` |
| `systems_used` | yes | list of class names (must start with a capital letter) |
| `monetization` | yes | `{ads, iap, energy_system, pay_to_win}`. `ads`: `none`, `optional_rewarded`, `interstitial`. `iap`: `none`, `cosmetic`, `remove_ads`, `content`. `energy_system`: boolean. `pay_to_win` must be `false` |
| `tuning` | no | a `res://` path |
| `scenes`, `difficulty`, `scoring`, `accessibility` | no | free-form objects |
| `acceptance` | no | list of strings |

The schema cannot express `pay_to_win: true`. The project's ethics rule is part of the format.

## Mechanic spec format

Source: `addons/opengamekit/schemas/mechanic_spec.schema.json`.

| Key | Required | Type and allowed values |
|---|---|---|
| `spec_version` | yes | `1` |
| `id` | yes | snake_case string |
| `name` | yes | non-empty string |
| `status` | yes | `planned`, `experimental` or `implemented` |
| `summary` | yes | string, at least 5 characters |
| `trigger` | yes | `{input, condition?}`. `input` is one of `tap`, `swipe`, `hold`, `release`, `automatic`, `collision`, `timer` |
| `rules` | yes | list (at least one) of strings, each at least 5 characters |
| `parameters` | yes | list of `{name, type, source?, description?}`. `type` is `int`, `float`, `bool` or `string`. `source` looks like `Class.member` |
| `events` | yes | list of strings (signal or event names) |
| `implementation` | yes | list of `res://` paths |
| `tests` | yes | list of `res://` paths |

**Write rules as single testable sentences.** Each rule should map to at least one assertion. "Feels
punchy" is not a rule. "Folding maps lane i to lane 3 - i and swaps left/right arrows" is.

## Example: the FOLDBACK fold mechanic

`examples/foldback/design/mechanics/fold.json`:

```json
{
  "$schema": "../../../../addons/opengamekit/schemas/mechanic_spec.schema.json",
  "spec_version": 1,
  "id": "fold",
  "name": "Fold",
  "status": "implemented",
  "summary": "A tap mirrors the next unentered panel across the track centre.",
  "trigger": {"input": "tap", "condition": "run is playing and an unentered panel exists"},
  "rules": [
    "Only the first panel whose start row is ahead of the player can be folded",
    "Folding maps lane i to lane 3 - i and swaps left/right arrows",
    "Tapping again unfolds the panel (fold is a toggle)",
    "A panel the player has entered can no longer be folded",
    "The lane count is even so no lane is its own mirror image",
    "A fold within clutch_rows of entering, when the other orientation would have been lethal, is a clutch"
  ],
  "parameters": [
    {"name": "clutch_rows", "type": "float", "source": "FoldbackTuning.clutch_rows", "description": "Late-fold window in rows"},
    {"name": "points_clutch", "type": "int", "source": "FoldbackTuning.points_clutch"}
  ],
  "events": ["panel_folded", "panel_entered", "foldback.fold"],
  "implementation": ["res://examples/foldback/scripts/sim/foldback_sim.gd", "res://examples/foldback/scripts/sim/foldback_panel.gd", "res://examples/foldback/scripts/view/panel_view.gd"],
  "tests": ["res://tests/godot/foldback/test_foldback_panel.gd", "res://tests/godot/foldback/test_foldback_sim.gd"]
}
```

Each rule has a matching test. For example, "A panel the player has entered can no longer be folded"
is `test_fold_only_affects_next_unentered_panel`, and "no lane is its own mirror image" is
`test_every_lane_changes_under_mirror`.

The other FOLDBACK mechanic specs are good models too:

| Spec | Trigger | Shows |
|---|---|---|
| `shift_arrows.json` | `automatic` (orb enters an arrow cell) | rules that interact with another mechanic (folding reverses arrows) |
| `gems_and_combo.json` | `automatic` | six tuning parameters traced to `FoldbackTuning` and a framework file (`combo_tracker.gd`) in `implementation` |
| `shield.json` | `automatic` | a rule about what the design must *not* rely on ("Panel fairness never relies on shields") |
| `procedural_panels.json` | `automatic` | fairness rules checked by tests across many seeds |

The game spec (`examples/foldback/design/game.json`) also records the scoring and difficulty in
plain words, the accessibility features and acceptance criteria. Several of the criteria name the
test that checks them, for example: "Every generated panel is survivable from every lane
(test_foldback_generator)".

## How `ogk validate` cross-checks specs

| Rule | Check |
|---|---|
| SPEC001 | each spec is valid JSON and matches its schema |
| SPEC002 | the game spec from `ogk.json`, every `mechanics` file, and every `implementation`, `tests`, `scenes` and `tuning` path exists |
| SPEC003 | every `systems_used` entry is a real `class_name` in the project |
| SPEC004 | every parameter `source` such as `FoldbackTuning.clutch_rows` is a real class with that member variable |

So if you rename `clutch_rows` in `FoldbackTuning`, delete a test file, or drop a framework system
but leave it in `systems_used`, `ogk validate` fails and names the spec. Details and fixes:
[validation-rules.md](validation-rules.md#design-specs).

`ogk validate` does **not** check that rules are implemented correctly. Tests do that. It also does
not check that `events` names real signals.

## Workflow

1. Change or add the spec first (`ogk scaffold mechanic <name>` for a new one).
2. Write a failing test for each new rule.
3. Implement until the tests pass.
4. `ogk validate` and `ogk test`.
5. Set `status` to `implemented` when it is done.

`ogk context` includes each mechanic's id, status and summary in `.ogk/context.md`, so agents see
the design next to the code. `ogk ai spec "<idea>"` can draft a mechanic spec, which the CLI checks
against the schema before printing (optional, see [ai-integration.md](ai-integration.md)).
