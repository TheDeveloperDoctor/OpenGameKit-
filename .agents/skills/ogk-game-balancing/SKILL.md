---
name: ogk-game-balancing
description: Tune FOLDBACK difficulty, pacing and scoring through FoldbackTuning / default_tuning.tres and OGKDifficultyCurve, using FoldbackAutopilot and the headless playthrough tests as the balancing harness. Use when changing speed, hazard rates, panel sizes, scoring or the difficulty ramp, or when players report the game is too hard, too easy or too long.
---

# OGK game balancing

## When to use
- "Make it harder after a minute", "runs are too short", "gems are worthless", "combo never breaks".
- Any edit to `examples/foldback/data/default_tuning.tres`, `examples/foldback/scripts/sim/foldback_tuning.gd`, or the difficulty curve.

## Balancing model
- `FoldbackSim.level()` = `tuning.difficulty.level_at(time)` (an `OGKDifficultyCurve`: `ramp_seconds`, `exponent`, `start_level`). In the repo: 80 s ramp, exponent 0.9, start 0.
- Each `*_easy`/`*_hard` pair is lerped by level: speed via `FoldbackSim.speed()`, rows/hazard/shift inside `FoldbackPanelGenerator`.
- Design targets in `examples/foldback/design/game.json`: session 15-90 s, restart instant. Acceptance: "An attentive player can survive 90 s on any seed; an idle player dies quickly".
- Every field, its effect and the tests that pin it: [references/tuning-map.md](references/tuning-map.md). Read it before changing values.

## Workflow
1. State the goal as a measurable target (e.g. "idle players die within 2-30 s on average; autopilot still survives 90 s; median clutches per 40 s > 0").
2. Measure the current behaviour with the harness: `python3 scripts/ogk.py test --filter test_foldback_playthrough`. For numbers the tests don't print, write a temporary probe test (below), read the values from `messages` in `.ogk/reports/test.json`, then delete the probe or turn it into a real assertion.
3. Change values in `default_tuning.tres` only (numbers never go into code). New knob: add an `@export` to `FoldbackTuning`, a value in the `.tres`, and a spec `parameters[]` entry with `source: "FoldbackTuning.<member>"` (SPEC004).
4. Re-run the harness and the generator tests. Check that the autopilot still survives (fairness) and idle play still dies (challenge).
5. Sync the human-readable copies: `game.json` `difficulty.curve`/`difficulty.scales`/`scoring`, and the mechanic specs' rules if a rule's wording depends on a number.
6. Add a `CHANGELOG.md` line with old → new values and the measured effect.

## Implementation standards
- Tune with many seeds (the harness uses `SEEDS := [1, 2, 3, 4, 5, 6, 7, 8]`). Never balance on one lucky seed.
- `FoldbackAutopilot` is a perfect-information player limited by `reaction_rows` (default 3.0). Lower `reaction_rows` to approximate humans who decide late. Its survival proves the game is fair, not that it is fun. Say so when reporting.
- Keep `ramp_seconds` short enough that `test_runs_reach_max_difficulty_within_ninety_seconds` holds (level 1.0 at 90 s), or change that test together with the `session.max_seconds` design target.
- Changing hazard/shift rates or `generator_attempts` changes the fallback rate. Re-check `test_panels_above_threshold_contain_a_decision` (at least 95% at level 0.6).
- Scoring changes alter high-score comparability. Note it in `CHANGELOG.md`.
- Ethics: difficulty is never sold or relaxed for money (see `$ogk-ethical-monetization`).

## Validation
```bash
python3 scripts/ogk.py test --filter test_foldback_playthrough
python3 scripts/ogk.py test --filter test_foldback_generator
python3 scripts/ogk.py test --filter test_foldback_sim
python3 scripts/ogk.py validate          # SPEC004 for new parameters
python3 scripts/ogk.py test
```

## Examples
Current tuning (`examples/foldback/data/default_tuning.tres`, excerpt):
```
[sub_resource type="Resource" id="Resource_curve"]
ramp_seconds = 80.0
exponent = 0.9
...
speed_easy = 3.0
speed_hard = 8.0
hazard_easy = 0.2
hazard_hard = 0.42
```
Harness assertion (`tests/godot/foldback/test_foldback_playthrough.gd`):
```gdscript
var average := total_time / SEEDS.size()
assert_between(average, 2.0, 30.0, "average idle survival %.1fs" % average)
```
Probe test pattern for experiments (temporary; uses only existing APIs):
```gdscript
extends OGKTestCase
const U := preload("res://tests/godot/foldback/foldback_test_utils.gd")

func test_probe_hazard_hard() -> void:
	var t := U.tuning()
	t.hazard_hard = 0.5
	var pilot := FoldbackAutopilot.new()
	pilot.reaction_rows = 1.5
	var lines: PackedStringArray = []
	for s: int in [1, 2, 3, 4, 5, 6, 7, 8]:
		var sim := FoldbackSim.new(t, s)
		while sim.alive and sim.time < 90.0:
			pilot.think(sim)
			sim.update(1.0 / 60.0)
		lines.append("seed %d: t=%.1f score=%d clutches=%d" % [s, sim.time, sim.score, sim.clutches])
	fail("PROBE " + " | ".join(lines))  # intentional: failure messages are what the report records
```
Run it with `python3 scripts/ogk.py test --filter test_probe` and read `messages` in `.ogk/reports/test.json`. The probe fails on purpose; delete it before finishing.

## Completion criteria
- [ ] Goal stated as numbers; before/after measured on all 8 harness seeds.
- [ ] Values changed only in `default_tuning.tres` (plus `@export` + spec parameter for new knobs).
- [ ] Playthrough, generator and sim tests pass; `ogk validate` shows 0 errors.
- [ ] `game.json` difficulty/scoring text and `CHANGELOG.md` match the new numbers.
- [ ] Report says what the autopilot result proves (fairness) and what it does not (fun, human skill curve).
