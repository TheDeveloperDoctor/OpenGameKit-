class_name FoldbackSim
extends RefCounted
## Complete FOLDBACK game rules with no rendering, input or audio.
##
## The player advances one row at a time along a 4-lane track built from
## [FoldbackPanel]s. [method fold] mirrors the next panel the player has not
## entered yet. Everything is deterministic for a given seed and sequence of
## [method update]/[method fold] calls, which is what makes headless gameplay
## tests and replays possible.

signal stepped(row: int, lane: int, from_lane: int)
signal shifted(row: int, from_lane: int, to_lane: int)
signal gem_collected(row: int, lane: int)
signal shield_collected(row: int, lane: int)
signal shield_broken(row: int, lane: int)
signal panel_added(panel: FoldbackPanel)
signal panel_removed(panel: FoldbackPanel)
signal panel_folded(panel: FoldbackPanel)
signal panel_entered(panel: FoldbackPanel, decided: bool, clutch: bool)
signal panel_cleared(panel: FoldbackPanel, perfect: bool)
signal score_changed(score: int, multiplier: int)
signal died(row: int, lane: int)

const P := preload("res://examples/foldback/scripts/sim/foldback_panel.gd")
const START_LANE := 1
const LOOKAHEAD_ROWS := 16
const KEEP_BEHIND_ROWS := 8

var tuning: FoldbackTuning
var health: OGKHealth
var combo: OGKComboTracker
var seed_value: int
var time: float = 0.0
var row: int = 0
var lane: int = START_LANE
## Lane the player will occupy on the next row (differs from [member lane] after an arrow).
var next_lane: int = START_LANE
var progress: float = 0.0
var score: int = 0
var gems: int = 0
var clutches: int = 0
var folds: int = 0
var alive: bool = true
var panels: Array[FoldbackPanel] = []

var _rng := RandomNumberGenerator.new()
var _generator: FoldbackPanelGenerator
var _next_panel_row: int = 0


func _init(game_tuning: FoldbackTuning, run_seed: int = 0) -> void:
	assert(game_tuning != null and game_tuning.difficulty != null, "FoldbackSim needs tuning with a difficulty curve")
	tuning = game_tuning
	health = OGKHealth.new(1, 1)
	combo = OGKComboTracker.new(tuning.combo_step, tuning.combo_max_multiplier, tuning.combo_timeout)
	_generator = FoldbackPanelGenerator.new(_rng, tuning)
	reset(run_seed)


## Starts a fresh run. Emits [signal panel_removed] for every old panel first.
func reset(run_seed: int) -> void:
	for panel in panels:
		panel_removed.emit(panel)
	panels.clear()
	seed_value = run_seed
	_rng.seed = run_seed
	time = 0.0
	row = 0
	lane = START_LANE
	next_lane = START_LANE
	progress = 0.0
	score = 0
	gems = 0
	clutches = 0
	folds = 0
	alive = true
	health.reset()
	combo.reset()
	_next_panel_row = tuning.lead_in_rows
	_ensure_panels()


func level() -> float:
	return tuning.difficulty.level_at(time)


## Rows per second at the current difficulty.
func speed() -> float:
	return lerpf(tuning.speed_easy, tuning.speed_hard, level())


## Continuous position in rows (row + progress toward the next row).
func position() -> float:
	return row + progress


## Advances the run by [param delta] seconds.
func update(delta: float) -> void:
	if not alive or delta <= 0.0:
		return
	time += delta
	combo.update(delta)
	progress += delta * speed()
	while progress >= 1.0 and alive:
		progress -= 1.0
		_step()


## Folds the next unentered panel. Returns false when nothing can be folded.
func fold() -> bool:
	if not alive:
		return false
	var panel := active_panel()
	if panel == null:
		return false
	panel.fold(panel.start_row - position())
	folds += 1
	panel_folded.emit(panel)
	return true


## The panel a fold would affect: the first one not yet entered.
func active_panel() -> FoldbackPanel:
	for panel in panels:
		if panel.start_row > row:
			return panel
	return null


func panel_at_row(at_row: int) -> FoldbackPanel:
	for panel in panels:
		if panel.contains_row(at_row):
			return panel
	return null


## Cell at a global row/lane as currently oriented (EMPTY outside panels).
func cell_at(at_row: int, at_lane: int) -> int:
	var panel := panel_at_row(at_row)
	return panel.cell_at(at_row - panel.start_row, at_lane) if panel else P.EMPTY


## Predicted path from the current position for up to [param max_rows] rows,
## assuming no further folds. Returns {cells: Array[Vector2i] (lane, row), dies: bool}.
func predict_path(max_rows: int) -> Dictionary:
	var cells: Array[Vector2i] = [Vector2i(lane, row)]
	var at_lane := next_lane
	var shields := health.shield
	for r in range(row + 1, row + 1 + max_rows):
		var cell := cell_at(r, at_lane)
		cells.append(Vector2i(at_lane, r))
		if cell == P.HAZARD:
			if shields == 0:
				return {"cells": cells, "dies": true}
			shields -= 1
		at_lane = P.step_lane(cell, at_lane)
	return {"cells": cells, "dies": false}


func _step() -> void:
	var from_lane := lane
	row += 1
	lane = next_lane
	_add_score(tuning.points_row)
	var previous := panel_at_row(row - 1)
	if previous and previous.end_row() == row - 1:
		_clear_panel(previous)
	var panel := panel_at_row(row)
	if panel and row == panel.start_row:
		_enter_panel(panel)
	_resolve_cell(panel)
	if alive:
		_ensure_panels()
		_prune_panels()
		stepped.emit(row, lane, from_lane)


func _resolve_cell(panel: FoldbackPanel) -> void:
	next_lane = lane
	if panel == null:
		return
	var local_row := row - panel.start_row
	var cell := panel.cell_at(local_row, lane)
	match cell:
		P.HAZARD:
			_hit_hazard()
			return
		P.GEM:
			panel.consume(local_row, lane)
			panel.gems_collected += 1
			gems += 1
			combo.hit()
			_add_score(tuning.points_gem)
			gem_collected.emit(row, lane)
		P.SHIELD:
			panel.consume(local_row, lane)
			if health.add_shield():
				shield_collected.emit(row, lane)
	next_lane = P.step_lane(cell, lane)
	if next_lane != lane:
		shifted.emit(row, lane, next_lane)


func _hit_hazard() -> void:
	health.damage(1)
	if health.is_dead():
		alive = false
		died.emit(row, lane)
	else:
		shield_broken.emit(row, lane)


func _enter_panel(panel: FoldbackPanel) -> void:
	panel.entered = true
	var now := P.simulate(panel.cells, panel.rows, lane, panel.folded)
	var other := P.simulate(panel.cells, panel.rows, lane, not panel.folded)
	var decided: bool = now["alive"] and not other["alive"]
	var clutch := decided and panel.last_fold_distance <= tuning.clutch_rows
	panel.set_meta(
		&"best_gems", maxi(int(now["gems"]) if now["alive"] else 0, int(other["gems"]) if other["alive"] else 0)
	)
	if clutch:
		clutches += 1
		combo.hit()
		_add_score(tuning.points_clutch)
	panel_entered.emit(panel, decided, clutch)


func _clear_panel(panel: FoldbackPanel) -> void:
	var best_gems := int(panel.get_meta(&"best_gems", 0))
	var perfect := best_gems > 0 and panel.gems_collected >= best_gems
	if perfect:
		combo.hit()
		_add_score(tuning.points_perfect)
	elif best_gems > 0 and panel.gems_collected == 0:
		combo.break_combo()
	panel_cleared.emit(panel, perfect)


func _add_score(points: int) -> void:
	score += points * combo.multiplier()
	score_changed.emit(score, combo.multiplier())


func _ensure_panels() -> void:
	while _next_panel_row <= row + LOOKAHEAD_ROWS:
		var panel := _generator.generate(_next_panel_row, level())
		panels.append(panel)
		_next_panel_row += panel.rows
		panel_added.emit(panel)


func _prune_panels() -> void:
	while not panels.is_empty() and panels[0].end_row() < row - KEEP_BEHIND_ROWS:
		panel_removed.emit(panels.pop_front())
