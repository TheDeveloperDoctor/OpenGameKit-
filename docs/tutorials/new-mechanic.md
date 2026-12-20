# Tutorial: add a new mechanic

This tutorial adds a **near miss** mechanic to FOLDBACK: passing right next to a spike scores a
bonus. You will scaffold it, write the spec, implement a pure-logic class with tests, trace the
tuning number to code, and wire it into the sim.

The repository does not contain this mechanic. All the code below was run in a scratch copy of the
repository, where `ogk validate` reported 0 errors and `ogk test` reported `126/126 passed`. Follow
along in your own branch.

## 1. Scaffold

```bash
ogk scaffold mechanic near_miss --game foldback --summary "Passing right next to a spike scores a near-miss bonus."
```

```text
created examples/foldback/design/mechanics/near_miss.json
created examples/foldback/scripts/mechanics/near_miss.gd
created tests/godot/foldback/test_near_miss.gd
next: describe the rules in the spec, implement them, replace the pending test, run `ogk test`
```

The command also appended `mechanics/near_miss.json` to `examples/foldback/design/game.json`. It
rewrites that file with 2-space JSON indentation, so expect formatting-only changes in your diff.

The class name is the game id plus the mechanic name in PascalCase: `FoldbackNearMiss`. Run
`ogk test --filter near_miss` now and you get two passing template tests and one pending test,
`test_rules_from_spec`.

## 2. Write the spec first

Replace the template rules in `examples/foldback/design/mechanics/near_miss.json`. Each rule is one
sentence you can test:

```json
{
  "$schema": "../../../../addons/opengamekit/schemas/mechanic_spec.schema.json",
  "spec_version": 1,
  "id": "near_miss",
  "name": "Near Miss",
  "status": "experimental",
  "summary": "Passing right next to a spike scores a near-miss bonus.",
  "trigger": {"input": "automatic", "condition": "the orb enters a row"},
  "rules": [
    "Entering a row with a spike in an adjacent lane is a near miss",
    "Spikes two or more lanes away do not count, and walls are not spikes",
    "A spike in the orb's own lane is never a near miss, even when a shield absorbs it",
    "A near miss adds points_near_miss times the multiplier"
  ],
  "parameters": [
    {"name": "points_near_miss", "type": "int", "source": "FoldbackTuning.points_near_miss", "description": "Bonus before the multiplier"}
  ],
  "events": ["triggered"],
  "implementation": ["res://examples/foldback/scripts/mechanics/near_miss.gd"],
  "tests": ["res://tests/godot/foldback/test_near_miss.gd"]
}
```

`trigger.input` must be one of the values the schema allows (`automatic` here). The format is in
[design-specs.md](../design-specs.md). Now run the validator:

```bash
ogk validate
```

```text
[ERROR] SPEC004 examples/foldback/design/mechanics/near_miss.json: parameter source FoldbackTuning.points_near_miss not found
    hint: point `source` at an existing Class.member so balance changes stay traceable
ogk validate: 1 error, 0 warnings, 0 infos
```

The spec promises a tuning value that does not exist yet. Add it to the `Scoring` group in
`examples/foldback/scripts/sim/foldback_tuning.gd`, after `points_perfect`:

```gdscript
## Bonus for passing right next to a spike (before the multiplier).
@export var points_near_miss: int = 5
```

`ogk validate` now reports `0 errors`. Because the field has a default, `default_tuning.tres` keeps
working. Set the value there if you want a different number, and keep balancing numbers out of code.

## 3. Write the tests

Replace `tests/godot/foldback/test_near_miss.gd`, one test (or more) per rule.
`FoldbackTestUtils.cells()` turns a string into a row of cells: `.` empty, `X` spike, `G` gem,
`<` and `>` arrows, `S` shield.

```gdscript
extends OGKTestCase
## Tests for FoldbackNearMiss (spec: res://examples/foldback/design/mechanics/near_miss.json).

const U := preload("res://tests/godot/foldback/foldback_test_utils.gd")


func test_spike_in_adjacent_lane_is_a_near_miss() -> void:
	var mechanic := FoldbackNearMiss.new()
	var calls := watch(mechanic.triggered)
	assert_true(mechanic.check(U.cells([".X.."]), 2))
	assert_eq(calls, [[{"lane": 2}]])
	assert_eq(mechanic.count, 1)


func test_spike_two_lanes_away_does_not_count() -> void:
	assert_false(FoldbackNearMiss.new().check(U.cells(["X..."]), 2))


func test_walls_are_not_spikes() -> void:
	var mechanic := FoldbackNearMiss.new()
	assert_false(mechanic.check(U.cells(["...."]), 0))
	assert_true(mechanic.check(U.cells([".X.."]), 0))
	assert_true(mechanic.check(U.cells(["..X."]), 3))


func test_spike_in_own_lane_is_never_a_near_miss() -> void:
	# The orb only survives this with a shield; that is a hit, not a near miss.
	assert_false(FoldbackNearMiss.new().check(U.cells(["XX.."]), 1))


func test_disabled_mechanic_has_no_effect() -> void:
	var mechanic := FoldbackNearMiss.new()
	mechanic.enabled = false
	assert_false(mechanic.check(U.cells([".X.."]), 2))
	assert_eq(mechanic.count, 0)
```

Run them with `ogk test --filter near_miss`. They fail with lines such as
`[SCRIPT ERROR] Invalid call. Nonexistent function 'check' in base 'RefCounted (FoldbackNearMiss)'`,
because the template class only has `trigger()`.

## 4. Implement the pure-logic class

Replace `examples/foldback/scripts/mechanics/near_miss.gd`. It is a `RefCounted` with no nodes, input
or audio. It only answers a question and emits a signal:

```gdscript
class_name FoldbackNearMiss
extends RefCounted
## Passing right next to a spike scores a near-miss bonus.
##
## Pure gameplay logic for the "near_miss" mechanic (spec: res://examples/foldback/design/mechanics/near_miss.json).
## Keep rendering, input and audio out of this class so it stays testable
## headlessly; drive presentation from its signals.

signal triggered(payload: Dictionary)

const P := preload("res://examples/foldback/scripts/sim/foldback_panel.gd")

var enabled: bool = true
## Near misses since the last [method reset].
var count: int = 0


## Checks the row the orb has just entered. [param row_cells] holds that row's
## [constant FoldbackPanel.LANES] cells as currently oriented. Returns true for a near miss.
func check(row_cells: PackedByteArray, lane: int) -> bool:
	if not enabled or row_cells[lane] == P.HAZARD:
		return false
	var left := lane > 0 and row_cells[lane - 1] == P.HAZARD
	var right := lane < P.LANES - 1 and row_cells[lane + 1] == P.HAZARD
	if not (left or right):
		return false
	count += 1
	triggered.emit({"lane": lane})
	return true


func reset() -> void:
	count = 0
```

The class takes cells "as currently oriented", so it never needs to know about folding.
`FoldbackSim.cell_at()` already handles the mirror.

```bash
ogk test --filter near_miss
```

```text
godot: 5/5 passed, 0 failed, 0 pending, 0 errors, 0 runtime script errors (239 ms)
PASS — report: /path/to/OpenGameKit/.ogk/reports/test.json
```

## 5. Wire it into the sim

The last rule ("adds points_near_miss times the multiplier") belongs to the game rules, so it goes in
`FoldbackSim`. Make three small changes in `examples/foldback/scripts/sim/foldback_sim.gd`:

```gdscript
# 1. a member, next to `panels`
var near_miss := FoldbackNearMiss.new()

# 2. in reset(), after combo.reset()
	near_miss.reset()

# 3. in _step(), right after _resolve_cell(panel):
	if alive:
		_check_near_miss()
		_ensure_panels()
		# ...rest unchanged

# and a new helper
func _check_near_miss() -> void:
	var row_cells := PackedByteArray()
	for at_lane in P.LANES:
		row_cells.append(cell_at(row, at_lane))
	if near_miss.check(row_cells, lane):
		_add_score(tuning.points_near_miss)
```

`_add_score()` already multiplies by the combo multiplier. Add a test for the rule at the sim level:

```gdscript
func test_sim_scores_near_miss_with_multiplier() -> void:
	var sim := FoldbackSim.new(U.tuning(), 1)
	U.install_panels(sim, [["....", "X..."]], 1)
	U.step_rows(sim, 2)
	assert_true(sim.alive)
	assert_eq(sim.near_miss.count, 1)
	assert_eq(sim.score, 2 * sim.tuning.points_row + sim.tuning.points_near_miss)
```

The orb starts in lane 1 (`FoldbackSim.START_LANE`), so the spike in lane 0 of the second row is
adjacent. Add `res://examples/foldback/scripts/sim/foldback_sim.gd` to the spec's
`implementation` list too.

## 6. Verify everything

```bash
ogk validate     # ogk validate: 0 errors, 0 warnings, 0 infos
ogk test         # godot: 126/126 passed, ... (with the 6 new tests)
```

The whole suite matters, not just your file. `test_foldback_playthrough.gd` still proves every seed
is survivable, and `test_same_seed_and_inputs_replay_identically` still proves determinism. The
change keeps `foldback_sim.gd` at 266 lines, under the 300-line limit (GD005).

## 7. Presentation (optional)

To show feedback, connect to the signal in the view layer, never the other way round. For example,
in `FoldbackWorld.bind()`:

```gdscript
sim.near_miss.triggered.connect(func(p: Dictionary) -> void:
	_fx.popup("+%d" % (sim.tuning.points_near_miss * sim.combo.multiplier()),
		L.cell_position(p["lane"], sim.row), L.COLOR_HAZARD))
```

A new on-screen word would also need a key in `examples/foldback/i18n/strings.csv` for `en`, `es`
and `pt_BR`. This presentation snippet was not part of the verified run. Check it in the game
before relying on it.

## 8. Finish

- Set `"status": "implemented"` in the spec when it is done.
- Add a line to `CHANGELOG.md` under *Unreleased*.
- If you added `##` doc comments to framework code, run `ogk docs`. Not needed here, because the
  mechanic lives in the game.

The same steps work for your own game. In a project made by `ogk init`, the files go to
`game/scripts/mechanics/` and `tests/godot/<game id>/`.
