---
name: ogk-bug-investigation
description: Reproduce and fix bugs in OpenGameKit or FOLDBACK - read .ogk/reports/test.json and Godot SCRIPT ERROR output, replay a run with --seed=N, write a failing OGKTestCase first, fix the root cause, then verify. Use when something crashes, a test fails, a run behaves wrongly, or a player reports an issue.
---

# OGK bug investigation

## When to use
- `ogk test` or `ogk validate` fails, or Godot prints `SCRIPT ERROR`.
- Gameplay misbehaves ("died on a safe lane", "score jumped", "stuck after pause").
- A player report includes a seed (the results screen shows `seed N`, and high-score entries store `{"seed", "time"}`).

## Workflow
1. **Collect evidence before guessing.**
   - Tests: `python3 scripts/ogk.py test` → open `.ogk/reports/test.json`. Failures are under `suites.godot.results[]` with `status` `failed`/`error`, `messages` (each ends with `(line N)` of the assertion). Engine errors are under `suites.godot.runtime_errors[]` as `{message, where}`, parsed by `ogk.godot.script_errors()` from `SCRIPT ERROR:`/`USER SCRIPT ERROR:` lines and the following `at:` line. If the runner crashed, the report has `error` and `output_tail`.
   - Static: `python3 scripts/ogk.py validate --json` (findings with rule, file, line, hint). Add `--godot` for real compile errors (GODOT001).
2. **Reproduce deterministically.**
   - Gameplay: `godot --path . res://examples/foldback/scenes/game.tscn -- --seed=1234`. `game.gd` `_seed_from_args()` reads `--seed=` and every restart reuses that seed.
   - Headless: `FoldbackSim.new(FoldbackTestUtils.tuning(), 1234)` driven with a fixed `DT` and scripted `fold()` calls, or the autopilot. The seed fixes panel generation. Exact replay also needs the same `update(delta)`/`fold()` sequence, and live play clamps but does not fix `delta`.
   - Specific layout: `FoldbackTestUtils.install_panels(sim, [["....", ".X.."]], 1)` and `step_rows`.
3. **Write the failing test first** in the matching `tests/godot/<area>/test_<subject>.gd`, named after the expected behaviour. Run `ogk test --filter <name>` and confirm it fails for the reported reason.
4. **Find the root cause.** Usual suspects in this codebase:
   - Rules vs view disagreement: a view caching state instead of reading the sim (views must react to sim signals).
   - Order of operations in `FoldbackSim._step()` (clear previous panel → enter panel → resolve cell → ensure/prune panels).
   - RNG drift: something new consumed `_rng` or used global randomness.
   - Pooled node state not reset in `on_pool_release()`/`setup()`.
   - Pause: nodes without `PROCESS_MODE_ALWAYS` freeze, or input not `cancel()`ed on pause.
   - Stale class cache after adding a `class_name`: fix with `ogk test --reimport`.
   - Save problems: a corrupt save is moved to `<path>.corrupt` and `load_data()` returns `ERR_FILE_CORRUPT`. JSON numbers come back as floats, so read with `get_int`/`get_float`.
5. **Fix the cause**, not the symptom. If you must patch, say so and name the real fix.
6. **Verify:** the new test passes, the full suite passes, validate is clean. Add a `CHANGELOG.md` line under *Unreleased*.

## Implementation standards
- Never weaken or delete an assertion to make a test pass unless the spec changed. Update the spec in the same change if it did.
- Keep the regression test permanently; it documents the bug.
- Don't swallow errors to silence output. Return an `Error` and report it at the caller: `OGKSaveStore.save_data()` returns `Error`, and `OGK.flush()` reports a failure with `push_error`.
- Optional: `python3 scripts/ogk.py ai diagnose .ogk/reports/test.json` (needs `OPENAI_API_KEY`; `--dry-run` sends nothing). Verify its claims yourself.

## Validation
```bash
python3 scripts/ogk.py test --filter <new_test_name>     # fails before the fix, passes after
python3 scripts/ogk.py test
python3 scripts/ogk.py validate --godot
```

## Examples
Determinism contract that makes seed replay possible (`tests/godot/foldback/test_foldback_sim.gd`):
```gdscript
func test_same_seed_and_inputs_replay_identically() -> void:
	var a := _sim(42)
	var b := _sim(42)
	var pilot := FoldbackAutopilot.new()
	for i in 600:
		pilot.think(a)
		pilot.think(b)
		a.update(1.0 / 60.0)
		b.update(1.0 / 60.0)
	assert_eq(a.score, b.score)
```
Regression-style test for a reported edge case (`test_no_folds_after_death`):
```gdscript
U.install_panels(sim, [[".X.."]], 1)
U.step_rows(sim, 1)
assert_false(sim.fold())
```

## Completion criteria
- [ ] The bug was reproduced (seed, layout or failing test) before the fix.
- [ ] A regression test fails without the fix and passes with it.
- [ ] Root cause named in the report; any patch is labelled as one.
- [ ] `ogk test` shows 0 failed, 0 errors and 0 runtime script errors; `ogk validate` shows 0 errors (real lines quoted).
- [ ] `CHANGELOG.md` updated.
