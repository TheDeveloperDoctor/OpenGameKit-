# OGK testing patterns

Contents: 1 pure logic · 2 hand-built FOLDBACK panels · 3 signals · 4 tuning variants · 5 scenes · 6 input · 7 persistence · 8 statistical/generator · 9 playthroughs · 10 replay determinism

Snippets are copied from tests in `tests/godot/`, except the one marked *(pattern)*, which shows how to combine existing APIs.

## 1. Pure logic (framework)
Construct the class directly. No `OGK` autoload or scene is needed. See `tests/godot/framework/test_combo_tracker.gd`, `test_health.gd`, `test_state_machine.gd`.
```gdscript
extends OGKTestCase

func test_combo_multiplier() -> void:
	var combo := OGKComboTracker.new(5)
	combo.hit(5)
	assert_eq(combo.multiplier(), 2)
```

## 2. Hand-built FOLDBACK panels
`tests/godot/foldback/foldback_test_utils.gd` (`FoldbackTestUtils`, usually aliased `const U := preload(...)`):
- `U.cells(["....", ".X.."])` builds cells from 4-char rows (`.` empty, `X` spike, `G` gem, `<` `>` arrows, `S` shield). Its doc comment says "3 characters", but it asserts `P.LANES` (4).
- `U.install_panels(sim, layouts, first_row)` replaces generated panels.
- `U.step_rows(sim, n)` advances exactly n rows.
```gdscript
func test_arrow_shifts_lane_on_next_row() -> void:
	var sim := _sim()
	U.install_panels(sim, [["....", ".<..", "....", "...."]], 1)
	var shifts := watch(sim.shifted)
	U.step_rows(sim, 2)
	assert_eq(sim.next_lane, 0)
	U.step_rows(sim, 1)
	assert_eq(shifts, [[2, 1, 0]])
```
The player starts in `FoldbackSim.START_LANE` (1) at row 0.

## 3. Signals
`watch(sig)` returns a live Array; each emission appends its argument list.
```gdscript
var calls := watch(health.died)
health.damage(1)
assert_eq(calls.size(), 1)
```
Limit: up to 4 arguments, and trailing `null` arguments are dropped.

## 4. Tuning variants
Never edit the shared resource in memory. Use a duplicate *(pattern)*:
```gdscript
var t := U.tuning()          # deep duplicate of default_tuning.tres
t.hazard_hard = 0.5
var sim := FoldbackSim.new(t, 42)
```

## 5. Scenes (fixed delta)
`tests/godot/foldback/test_game_scene.gd`:
```gdscript
func before_each() -> void:
	_game = (load(GAME_SCENE) as PackedScene).instantiate()
	add_child(_game)
	await wait_frames(1)
	_game.set_process(false)

func after_each() -> void:
	get_tree().paused = false
	_game.queue_free()
	await wait_frames(1)

func _frames(count: int, pilot: FoldbackAutopilot = null) -> void:
	var sim: FoldbackSim = _game.get("sim")
	for i in count:
		if pilot:
			pilot.think(sim)
		_game._process(DT)
```
To start a run regardless of tutorial state: `if _fsm().is_in(&"ready"): _game._on_tap(Vector2.ZERO)`.
Timer-based UI (results after `RESULTS_DELAY`) can be awaited: `await get_tree().create_timer(0.75).timeout`.

## 6. Input
Feed synthetic events straight to the handler (`tests/godot/framework/test_one_finger_input.gd`):
```gdscript
func _touch(pressed: bool, pos: Vector2, index: int = 0) -> void:
	var e := InputEventScreenTouch.new()
	e.pressed = pressed
	e.position = pos
	e.index = index
	_input._unhandled_input(e)
```

## 7. Persistence
Use a dedicated `user://` file and clean every suffix (`tests/godot/framework/test_save_store.gd`):
```gdscript
const PATH := "user://ogk_unit_save_store.json"

func after_each() -> void:
	for suffix in ["", ".tmp", ".corrupt"]:
		if FileAccess.file_exists(PATH + suffix):
			DirAccess.remove_absolute(PATH + suffix)
```
`OGKSettings.new()` and `OGKAchievements.new()` accept a null store for session-only tests.

## 8. Statistical / generator tests
Seed the generator's RNG yourself and assert invariants over many samples (`test_foldback_generator.gd`):
```gdscript
func _generator(seed_value: int) -> FoldbackPanelGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return FoldbackPanelGenerator.new(rng, U.tuning())
```
Assert rates with explicit bounds and a message that prints the measured value, e.g. `"only %d/%d panels had a decision"`.

## 9. Playthroughs (balance and fairness harness)
`test_foldback_playthrough.gd` runs the sim without scenes:
```gdscript
func _run(seed_value: int, seconds: float, pilot: FoldbackAutopilot) -> FoldbackSim:
	var sim := FoldbackSim.new(U.tuning(), seed_value)
	var frames := int(seconds / DT)
	for i in frames:
		if pilot:
			pilot.think(sim)
		sim.update(DT)
		if not sim.alive:
			break
	return sim
```
`FoldbackAutopilot.reaction_rows` (default 3.0) models a later-deciding player (`1.0` in the clutch test).

## 10. Replay determinism
Same seed + same `update(DT)`/`fold()` sequence gives an identical run (`test_same_seed_and_inputs_replay_identically`). Use this pattern to lock in a reproduced bug: build the sim with the reported seed and script the folds.
