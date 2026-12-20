class_name FoldbackPanel
extends RefCounted
## A foldable section of the track: [member rows] × [constant LANES] cells.
## LANES is even on purpose: with an odd count the centre lane mirrors onto
## itself, so folding could never matter for a player standing in it.
##
## Folding mirrors the panel left↔right, which also flips shift arrows.
## The movement rules ([method step_lane], [method simulate]) live here so the
## generator's fairness check and the live simulation can never disagree.

enum { EMPTY, HAZARD, GEM, SHIFT_LEFT, SHIFT_RIGHT, SHIELD }

const LANES := 4
const MIRROR_CELL := {SHIFT_LEFT: SHIFT_RIGHT, SHIFT_RIGHT: SHIFT_LEFT}

var start_row: int
var rows: int
## Cells in base (unfolded) orientation, row-major.
var cells: PackedByteArray
var folded: bool = false
var entered: bool = false
var gem_total: int = 0
var gems_collected: int = 0
## Distance in rows between player and panel start at the most recent fold.
var last_fold_distance: float = INF
var fold_count: int = 0


func _init(first_row: int, row_count: int, base_cells: PackedByteArray) -> void:
	assert(base_cells.size() == row_count * LANES, "cell count must be rows * LANES")
	start_row = first_row
	rows = row_count
	cells = base_cells
	for c in cells:
		if c == GEM:
			gem_total += 1


func end_row() -> int:
	return start_row + rows - 1


func contains_row(row: int) -> bool:
	return row >= start_row and row <= end_row()


## Cell at [param local_row]/[param lane] as currently oriented.
func cell_at(local_row: int, lane: int) -> int:
	return oriented_cell(cells, local_row, lane, folded)


## Clears a collected cell (gem, shield) at the current orientation.
func consume(local_row: int, lane: int) -> void:
	var base_lane := mirror_lane(lane) if folded else lane
	cells[local_row * LANES + base_lane] = EMPTY


## Toggles orientation and remembers how late the fold was.
func fold(distance_rows: float) -> void:
	folded = not folded
	last_fold_distance = distance_rows
	fold_count += 1


static func mirror_lane(lane: int) -> int:
	return LANES - 1 - lane


static func mirror_cell(cell: int) -> int:
	return MIRROR_CELL.get(cell, cell)


static func oriented_cell(base: PackedByteArray, local_row: int, lane: int, is_folded: bool) -> int:
	if not is_folded:
		return base[local_row * LANES + lane]
	return mirror_cell(base[local_row * LANES + mirror_lane(lane)])


## Lane the player moves to after standing on [param cell] in [param lane].
## Arrows pointing into a wall do nothing.
static func step_lane(cell: int, lane: int) -> int:
	match cell:
		SHIFT_LEFT:
			return maxi(lane - 1, 0)
		SHIFT_RIGHT:
			return mini(lane + 1, LANES - 1)
	return lane


## Walks a panel from [param entry_lane] without shields.
## Returns {alive: bool, exit_lane: int, gems: int, path: PackedInt32Array}.
static func simulate(base: PackedByteArray, row_count: int, entry_lane: int, is_folded: bool) -> Dictionary:
	var lane := entry_lane
	var gems := 0
	var path := PackedInt32Array()
	for r in row_count:
		path.append(lane)
		var cell := oriented_cell(base, r, lane, is_folded)
		if cell == HAZARD:
			return {"alive": false, "exit_lane": lane, "gems": gems, "path": path}
		if cell == GEM:
			gems += 1
		lane = step_lane(cell, lane)
	return {"alive": true, "exit_lane": lane, "gems": gems, "path": path}
