---
name: ogk-game-testing
description: Write and run headless GDScript tests with OpenGameKit's OGKTestCase runner - unit tests for rules, hand-built FOLDBACK panels, signal watching, scene tests driven with a fixed delta, autopilot playthroughs, and reading .ogk/reports/test.json. Use when adding or fixing tests, or verifying any behaviour change with `ogk test`.
---

# OGK game testing

## When to use
- Any behaviour change (AGENTS.md requires tests for new behaviour).
- A failing or flaky test, or reading `ogk test` output.
- Deciding how to test rules, scenes, input, persistence or whole runs.

## Workflow
1. Find the existing file. Tests mirror the subject: `tests/godot/<area>/test_<subject>.gd` (areas: `framework`, `foldback`).
2. Write `test_*` methods on a script that `extends OGKTestCase`. Optional `before_each()`/`after_each()` may `await`.
3. Run one file or test while iterating, then the full suite:
   `python3 scripts/ogk.py test --filter test_foldback_sim` (the filter is a substring match on file path + method name).
4. Read failures in the console or in `.ogk/reports/test.json` (see below). Fix the code, not the assertion, unless the spec changed.
5. Report the real summary line, e.g. `godot: 120/120 passed, 0 failed, 0 pending, 0 errors, 0 runtime script errors (3483 ms)` and `PASS — report: ...`.

Pattern catalogue with copy-ready code: [references/testing-patterns.md](references/testing-patterns.md). Read it when writing a new kind of test.

## Runner rules (from `addons/opengamekit/testing/`)
- Discovery: every `test_*.gd` under `res://tests/godot` (`ogk.json` `tests.godot_dirs`). Files are sorted and each case is a `Node` added to the running tree.
- A test with **zero assertions fails** ("test made no assertions"). Use `pending("reason")` for specified-but-unbuilt behaviour; it is reported, not failed.
- Assertions: `assert_true/false`, `assert_eq` (type-strict, but int/float compare numerically), `assert_ne`, `assert_near(actual, expected, tolerance)`, `assert_between(actual, low, high)`, `assert_null/not_null`, `assert_has`, `fail(msg)`. Helpers: `watch(signal) -> Array` of argument arrays (up to 4 args; trailing `null`s trimmed), `await wait_frames(n)`.
- The run fails if Godot prints a `SCRIPT ERROR` even when every assertion passes (`runtime_errors` in the report).
- `ogk test` passes `--ogk-save-path=user://ogk_test_save.json`, so tests never touch the player's save. Unit tests of `OGKSaveStore` use their own `user://` path and delete it in `after_each`.

## Implementation standards
- Deterministic only: fixed seeds, fixed `DT := 1.0 / 60.0`, no wall-clock assertions, no `randf()`.
- Mutate a copy of tuning: `FoldbackTestUtils.tuning()` returns `default_tuning.tres` duplicated deep.
- Scenes: instance, `await wait_frames(1)`, `set_process(false)`, then call `_process(DT)` yourself. Unpause the tree and free the scene in `after_each`.
- Cover the happy path, edge cases (walls, last row, death), failures (illegal transition, `fold()` after death) and the spec's rules one by one.
- Bug fixes start with a test that fails for the reported reason (see `$ogk-bug-investigation`).
- Keep long statistical tests bounded. `test_every_generated_panel_is_fair` samples 300 panels × 5 levels; check `duration_ms` in the report.

## Validation
```bash
python3 scripts/ogk.py test                       # Godot suite; writes .ogk/reports/test.json and godot_tests.json
python3 scripts/ogk.py test --filter <text>
python3 scripts/ogk.py test --json                # full JSON on stdout
python3 scripts/ogk.py test --reimport            # rebuild class cache after adding class_name scripts
python3 scripts/ogk.py test --suite all           # adds the CLI pytest suite in tests/cli (pip install -e "tools/ogk_cli[dev]")
python3 scripts/ogk.py validate
```
Report shape: `suites.godot.{total, passed, failed, pending, errors, duration_ms, runtime_errors[{message, where}], results[{file, test, status, messages, duration_ms}]}` plus top-level `ok`. Some `WARNING:` lines in raw output are expected, because tests exercise failure paths on purpose (list in `docs/testing.md`, "Expected warnings in test output").

## Examples
Rule test with hand-built panels and a signal watch (`tests/godot/foldback/test_foldback_sim.gd`):
```gdscript
func test_hazard_kills_player() -> void:
	var sim := _sim()
	U.install_panels(sim, [["....", ".X..", "...."]], 1)
	var deaths := watch(sim.died)
	U.step_rows(sim, 3)
	assert_false(sim.alive)
	assert_eq(deaths, [[2, 1]])
```
Whole-run fairness with the autopilot (`tests/godot/foldback/test_foldback_playthrough.gd`): `FoldbackAutopilot` must survive 90 s on `SEEDS := [1, 2, 3, 4, 5, 6, 7, 8]`.

## Completion criteria
- [ ] New behaviour has tests covering the happy path, edge cases and failures; each spec rule is asserted.
- [ ] Tests are deterministic and don't touch the real save.
- [ ] `ogk test` passes with 0 failed, 0 errors and 0 runtime script errors; `pending` only where intentional.
- [ ] `ogk validate` reports 0 errors (tests are validated too).
