class_name FoldbackPanelGenerator
extends RefCounted
## Procedurally generates panels that are always fair.
##
## Fair = from every entry lane, at least one orientation (folded or not) is
## survivable without shields. Above [member FoldbackTuning.decision_min_level]
## a panel must also contain a real decision: some entry lane where exactly one
## orientation survives. Generation is rejection sampling with a deterministic
## RNG, bounded by [member FoldbackTuning.generator_attempts], with a guaranteed
## safe fallback. Cost: O(attempts × rows × LANES²) per panel.

const P := preload("res://examples/foldback/scripts/sim/foldback_panel.gd")

var _rng: RandomNumberGenerator
var _tuning: FoldbackTuning


func _init(rng: RandomNumberGenerator, tuning: FoldbackTuning) -> void:
	_rng = rng
	_tuning = tuning


## Generates the panel starting at [param start_row] for difficulty [param level].
func generate(start_row: int, level: float) -> FoldbackPanel:
	var rows := clampi(roundi(lerpf(_tuning.rows_easy, _tuning.rows_hard, level)), 2, 12)
	var needs_decision := level >= _tuning.decision_min_level
	for attempt in _tuning.generator_attempts:
		var cells := _random_cells(rows, level)
		if is_fair(cells, rows) and (not needs_decision or has_decision(cells, rows)):
			return FoldbackPanel.new(start_row, rows, cells)
	return FoldbackPanel.new(start_row, rows, _fallback_cells(rows))


## Every entry lane has at least one surviving orientation.
static func is_fair(cells: PackedByteArray, rows: int) -> bool:
	for lane in P.LANES:
		if not (P.simulate(cells, rows, lane, false)["alive"] or P.simulate(cells, rows, lane, true)["alive"]):
			return false
	return true


## Some entry lane where the player's fold choice decides survival.
static func has_decision(cells: PackedByteArray, rows: int) -> bool:
	for lane in P.LANES:
		if P.simulate(cells, rows, lane, false)["alive"] != P.simulate(cells, rows, lane, true)["alive"]:
			return true
	return false


func _random_cells(rows: int, level: float) -> PackedByteArray:
	var cells := PackedByteArray()
	cells.resize(rows * P.LANES)
	var hazard := lerpf(_tuning.hazard_easy, _tuning.hazard_hard, level)
	var shift := lerpf(_tuning.shift_easy, _tuning.shift_hard, level)
	var shield := _tuning.shield_chance if level >= _tuning.shield_min_level else 0.0
	# Row 0 stays empty: a visual "crease" and a moment to read the panel.
	for r in range(1, rows):
		var hazards_in_row := 0
		for lane in P.LANES:
			var cell := _roll_cell(hazard, shift, shield)
			if cell == P.HAZARD:
				hazards_in_row += 1
				if hazards_in_row == P.LANES:
					cell = P.EMPTY
			cells[r * P.LANES + lane] = cell
	return cells


func _roll_cell(hazard: float, shift: float, shield: float) -> int:
	var roll := _rng.randf()
	if roll < hazard:
		return P.HAZARD
	roll -= hazard
	if roll < shift:
		return P.SHIFT_LEFT if _rng.randf() < 0.5 else P.SHIFT_RIGHT
	roll -= shift
	if roll < _tuning.gem_chance:
		return P.GEM
	roll -= _tuning.gem_chance
	return P.SHIELD if roll < shield else P.EMPTY


func _fallback_cells(rows: int) -> PackedByteArray:
	var cells := PackedByteArray()
	cells.resize(rows * P.LANES)
	cells[(rows - 1) * P.LANES + _rng.randi_range(0, P.LANES - 1)] = P.GEM
	return cells
