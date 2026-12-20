---
name: ogk-mechanic-design
description: Design, specify and implement a gameplay mechanic the OpenGameKit way - spec JSON first (mechanic_spec.schema.json), rules as single testable sentences, parameters traced to tuning members (SPEC004), then pure-logic code and one test per rule. Use when adding or changing a game rule or mechanic in FOLDBACK or a new game; not for UI-only or performance work.
---

# OGK mechanic design

## When to use
- New mechanic ("add a double-tap dash"), changed rule ("arrows push two lanes"), or a new tunable number.
- Updating `examples/<game>/design/mechanics/*.json` or `design/game.json`.
- `ogk validate` reports SPEC001-SPEC004.

## Workflow
1. **Orient.** `ogk context` lists the game's mechanics with status and summary. Read the closest existing spec, e.g. `examples/foldback/design/mechanics/fold.json`.
2. **Specify first.** Either edit an existing spec or scaffold:
   `python3 scripts/ogk.py scaffold mechanic <snake_name> --game foldback --summary "One sentence."`
   This creates `examples/foldback/design/mechanics/<name>.json`, `examples/foldback/scripts/mechanics/<name>.gd` (class `Foldback<Pascal>`), `tests/godot/foldback/test_<name>.gd`, and appends the spec to `game.json` `mechanics`.
3. **Write rules** as single, observable, testable sentences ("Folding maps lane i to lane 3 - i and swaps left/right arrows"). Avoid vague words such as "feels" or "usually".
4. **Declare parameters.** Each tunable number becomes an `@export` on the game's tuning resource (`FoldbackTuning`) with a value in `data/default_tuning.tres`. Then add `{"name", "type", "source": "FoldbackTuning.<member>"}` to the spec.
5. **Decide placement.** FOLDBACK's mechanics live inside `FoldbackSim`/`FoldbackPanel`/`FoldbackPanelGenerator` because they share one step loop. Use the scaffolded standalone class only when the mechanic is separable. Either way: `RefCounted`, no nodes, signals for presentation.
6. **Test each rule.** Replace the scaffold's `pending(...)` test with assertions. Name tests after the rule (`test_fold_only_affects_next_unentered_panel`).
7. **Present.** Hook views to the new signals (see `FoldbackWorld.bind`). Add sounds through `FoldbackSetup.SOUNDS` and strings to `examples/foldback/i18n/strings.csv`.
8. **Close out.** Set spec `status` (`planned` → `experimental` → `implemented`). Keep `implementation`/`tests` paths accurate, update `game.json` `acceptance`/`scoring`/`difficulty` text if affected, and add a `CHANGELOG.md` line.

Full field reference: [references/mechanic-spec.md](references/mechanic-spec.md). Read it when writing or validating a spec.

## Implementation standards
- Rules are deterministic given seed + inputs; RNG comes from the owning system.
- Player-facing readability matters: if a rule is invisible, add presentation (FOLDBACK's `FoldbackPathPreview` exists so the fold rule is readable in seconds).
- One-finger first: map the trigger to `OGKOneFingerInput` signals (`tapped`, `swiped`, `hold_started`, `released`). Keyboard `ui_accept` already maps to a tap.
- Never let fairness depend on a random pickup ("Panel fairness never relies on shields", `shield.json`).
- Events listed in the spec are either sim signal names (`panel_folded`) or `OGK.events` names (`foldback.fold`).

## Validation
```bash
python3 scripts/ogk.py validate                       # SPEC001 schema, SPEC002 missing files, SPEC003 systems_used, SPEC004 parameter source
python3 scripts/ogk.py test --filter test_<name>
python3 scripts/ogk.py test --filter test_foldback_playthrough   # mechanic must not break fairness/challenge
python3 scripts/ogk.py test
```

## Examples
`examples/foldback/design/mechanics/fold.json` (excerpt):
```json
"trigger": {"input": "tap", "condition": "run is playing and an unentered panel exists"},
"rules": [
  "Only the first panel whose start row is ahead of the player can be folded",
  "Tapping again unfolds the panel (fold is a toggle)"
],
"parameters": [
  {"name": "clutch_rows", "type": "float", "source": "FoldbackTuning.clutch_rows", "description": "Late-fold window in rows"},
  {"name": "points_clutch", "type": "int", "source": "FoldbackTuning.points_clutch"}
]
```
The rule "only the first unentered panel" is `FoldbackSim.active_panel()` and is tested by `test_fold_only_affects_next_unentered_panel` in `tests/godot/foldback/test_foldback_sim.gd`, using hand-built panels:
```gdscript
U.install_panels(sim, [["....", "X..."], ["....", "X..."]], 1)
assert_true(sim.fold())
U.step_rows(sim, 1)
assert_true(sim.fold())
assert_true(sim.panels[0].folded, "entered panel is locked as it was")
```

## Completion criteria
- [ ] Spec exists, validates, and every rule has at least one asserting test.
- [ ] Every number is a tuning member referenced by a spec `source`; none are hard-coded in rules.
- [ ] Logic is pure `RefCounted`, deterministic, with presentation driven by signals.
- [ ] `ogk validate` 0 errors; `ogk test` passes, including `test_foldback_playthrough`.
- [ ] `game.json`, docs and `CHANGELOG.md` reflect the change.
