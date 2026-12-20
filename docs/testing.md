# Testing

OpenGameKit tests run **headless**: no window and no GPU, in a few seconds. They need no extra addon.
The framework includes its own small test base class, `OGKTestCase`, and a runner. The CLI itself
is tested with pytest.

```bash
ogk test                          # all GDScript tests
ogk test --filter test_combo      # only matching tests
ogk test --suite all              # GDScript + pytest
```

```text
godot: 120/120 passed, 0 failed, 0 pending, 0 errors, 0 runtime script errors (3578 ms)
PASS — report: /home/doctor/Desktop/OpenGameKit/.ogk/reports/test.json
```

## Writing a test

Tests live in `tests/godot/<area>/test_<subject>.gd`. They extend `OGKTestCase`, and every method
whose name starts with `test_` is a test.

```gdscript
extends OGKTestCase


func test_multiplier_steps_every_n_hits() -> void:
	var combo := OGKComboTracker.new(5)
	combo.hit(5)
	assert_eq(combo.multiplier(), 2)
```

Rules the runner enforces:

- **A test with no assertions fails** with the message `test made no assertions`.
- The file must be named `test_*.gd` and must extend `OGKTestCase`. Otherwise it is reported as an
  `error` (`Script does not extend OGKTestCase`, or `Script failed to load or parse`).
- Optional hooks `before_each()` and `after_each()` run around every test. Tests and hooks may
  use `await`.
- The test case is a `Node` inside the running scene tree, so you can `add_child()` scenes into it.

## `OGKTestCase` API

Source: `addons/opengamekit/testing/test_case.gd`. Every assertion takes an optional `message`,
which is printed in front of the failure detail. Failures also record the line number.

| Method | Passes when |
|---|---|
| `assert_true(condition: bool, message := "")` | `condition` is true |
| `assert_false(condition: bool, message := "")` | `condition` is false |
| `assert_eq(actual, expected, message := "")` | same type and equal. `int` and `float` compare by value (`2 == 2.0` passes) |
| `assert_ne(actual, unexpected, message := "")` | `actual != unexpected` |
| `assert_near(actual: float, expected: float, tolerance := 0.0001, message := "")` | within `tolerance` |
| `assert_between(actual: float, low: float, high: float, message := "")` | `low <= actual <= high` |
| `assert_null(value, message := "")` / `assert_not_null(...)` | the value is / is not `null` |
| `assert_has(container, item, message := "")` | `container` (Array, Dictionary, String, PackedStringArray) contains `item` |
| `fail(message: String)` | never (records a failure) |

Helpers:

- **`pending(reason: String)`** marks the test as pending. It is reported, but does not fail.
  Use it for behaviour that is specified but not built yet. `ogk scaffold mechanic` generates one.
- **`await wait_frames(count := 1)`** waits that many process frames.
- **`watch(sig: Signal) -> Array`** records every emission of a signal as an array of its
  arguments (up to four):

  ```gdscript
  var deaths := watch(sim.died)
  U.step_rows(sim, 3)
  assert_eq(deaths, [[2, 1]])      # one emission with row 2, lane 1
  ```

  Trailing `null` arguments are dropped from each record. Signals whose last argument can
  legitimately be `null` are recorded shorter.

A failure message looks like this:

```text
[FAILED] res://tests/godot/test_fail.gd::test_wrong
    - base points: expected 11, got 10 (line 5)
```

## The runner

`ogk test` launches `res://addons/opengamekit/testing/test_runner.tscn` like this:

```bash
godot --headless --path . res://addons/opengamekit/testing/test_runner.tscn -- \
    --dir=res://tests/godot --report=/abs/path/report.json --ogk-save-path=user://ogk_test_save.json [--filter=combo]
```

| User argument | Meaning |
|---|---|
| `--dir=res://...` | folder to search recursively for `test_*.gd`. Can be repeated. Default `res://tests/godot` |
| `--report=PATH` | write the JSON report here |
| `--filter=TEXT` | run only tests where `file path + method name` contains `TEXT` |
| `--ogk-save-path=user://...` | read by the `OGK` autoload, not by the runner. Moves the save file (see below) |

Files run in sorted order. The runner exits with 0 when there are no failures and no errors.
Before Godot starts, `ogk test` runs the import step if the class cache is missing or out of date
(`--reimport` forces it).

`ogk test` also scans Godot's output for `SCRIPT ERROR` lines. **Any runtime script error makes
the run fail**, even if every assertion passed. The errors are listed as `[SCRIPT ERROR] ...` and
counted in the summary.

### Report format

`.ogk/reports/test.json` combines all suites:

```json
{
  "tool": "ogk test",
  "suites": {
    "godot": {
      "tool": "ogk-test-runner",
      "godot_version": "4.7.2-stable (official)",
      "total": 120, "passed": 120, "failed": 0, "pending": 0, "errors": 0,
      "duration_ms": 3578,
      "results": [
        {"file": "res://tests/godot/foldback/test_foldback_generator.gd",
         "test": "test_every_generated_panel_is_fair",
         "status": "passed", "messages": [], "duration_ms": 458.43}
      ],
      "runtime_errors": [],
      "exit_code": 0,
      "ok": true
    }
  },
  "ok": true
}
```

`status` is one of `passed`, `failed`, `pending` or `error`. The runner's raw report (without
`runtime_errors`, `exit_code` and `ok`) is also saved as `.ogk/reports/godot_tests.json`. To get an
AI explanation of failures, pass the report to `ogk ai diagnose .ogk/reports/test.json` (optional,
see [ai-integration.md](ai-integration.md)).

## Keeping the player's save safe

The `OGK` autoload reads the `--ogk-save-path=` user argument at startup. `ogk test` and
`ogk benchmark` both pass `--ogk-save-path=user://ogk_test_save.json`, so tests never read or
overwrite the real `user://ogk_save.json`. Unit tests that build their own `OGKSaveStore` use their
own path and delete it in `after_each()`, as `tests/godot/framework/test_save_store.gd` does.

## Deterministic tests

- Use fixed seeds: `FoldbackSim.new(tuning, 1)`.
- Use a fixed `delta` (`const DT := 1.0 / 60.0`), never the real frame time.
- Copy shared resources before you change them: `FoldbackTestUtils.tuning()` returns
  `default_tuning.tres` duplicated, so a test cannot change the tuning for other tests.

## Unit tests of game rules

Because `FoldbackSim` is a plain `RefCounted`, a test can build exact situations.
`tests/godot/foldback/foldback_test_utils.gd` replaces generated panels with hand-written ones (`.`
empty, `X` spike, `G` gem, `<` `>` arrows, `S` shield, four characters per row):

```gdscript
const U := preload("res://tests/godot/foldback/foldback_test_utils.gd")

func test_hazard_kills_player() -> void:
	var sim := FoldbackSim.new(U.tuning(), 1)
	U.install_panels(sim, [["....", ".X..", "...."]], 1)
	var deaths := watch(sim.died)
	U.step_rows(sim, 3)
	assert_false(sim.alive)
	assert_eq(deaths, [[2, 1]])
```

## Headless gameplay tests with the autopilot

`FoldbackAutopilot` plays through the sim's public API. It folds only when its predicted path dies
and the folded path survives. `tests/godot/foldback/test_foldback_playthrough.gd` uses it to check
the game design itself, over eight seeds:

```gdscript
func test_attentive_player_can_survive_full_run() -> void:
	var pilot := FoldbackAutopilot.new()
	for seed_value: int in SEEDS:
		var sim := _run(seed_value, 90.0, pilot)
		assert_true(sim.alive, "seed %d died at row %d (t=%.1fs)" % [seed_value, sim.row, sim.time])
```

Other tests in the same file check that an idle player dies (average survival between 2 and 30 s),
that late folds count as clutches, and that difficulty reaches its maximum within 90 s. If you
change the tuning, these tests tell you whether the game is still fair.

## Scene tests with a fixed DT

`tests/godot/foldback/test_game_scene.gd` drives the **real** game scene frame by frame:

```gdscript
const DT := 1.0 / 60.0

func before_each() -> void:
	_game = (load(GAME_SCENE) as PackedScene).instantiate()
	add_child(_game)
	await wait_frames(1)        # let _ready() run
	_game.set_process(false)    # stop real-time updates...

func _frames(count: int, pilot: FoldbackAutopilot = null) -> void:
	for i in count:
		if pilot:
			pilot.think(_game.get("sim"))
		_game._process(DT)       # ...and step it ourselves with a fixed delta
```

The tests call controller methods directly (`_on_tap`, `pause()`, `restart()`) and inspect nodes
(`World/Camera`, `Results`). Remember to reset global state in `after_each()`. For example, these
tests set `get_tree().paused = false`.

## Python tests for the CLI

The CLI's tests are in `tests/cli/` and use pytest. `conftest.py` adds `tools/ogk_cli` to the path
and gives you a `make_project` fixture that builds a throwaway project.

```bash
pip install pytest            # in a venv, or: pip install -e "tools/ogk_cli[dev]"
python3 -m pytest tests/cli
ogk test --suite python       # the same, through ogk (uses tests.python from ogk.json)
```

```text
python: 21 passed in 0.10s
PASS — report: /home/doctor/Desktop/OpenGameKit/.ogk/reports/test.json
```

(21 at the time of writing.) The Godot suite's own report is also kept in
`.ogk/reports/godot_tests.json`; `ogk context` reads that file, so a Python-only run does not erase
the "Last ogk test" line.

## Expected warnings in test output

Some framework tests exercise failure paths on purpose. When you run the runner directly, you will
see lines like these. They are expected and do not mean a test failed:

```text
WARNING: OGKSaveStore: corrupt save at user://ogk_unit_save_store.json, moved aside
WARNING: OGKSettings: wrong type for haptics: String
WARNING: OGKStateMachine: illegal transition run -> idle
```
