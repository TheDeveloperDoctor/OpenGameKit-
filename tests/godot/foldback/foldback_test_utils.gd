class_name FoldbackTestUtils
extends RefCounted
## Shared fixtures for FOLDBACK tests.

const TUNING_PATH := "res://examples/foldback/data/default_tuning.tres"
const P := preload("res://examples/foldback/scripts/sim/foldback_panel.gd")


static func tuning() -> FoldbackTuning:
	return (load(TUNING_PATH) as FoldbackTuning).duplicate(true)


## Builds base cells from rows of 4 characters (one per lane): . empty, X hazard, G gem, < > arrows, S shield.
static func cells(rows: Array) -> PackedByteArray:
	var map := {".": P.EMPTY, "X": P.HAZARD, "G": P.GEM, "<": P.SHIFT_LEFT, ">": P.SHIFT_RIGHT, "S": P.SHIELD}
	var out := PackedByteArray()
	for line: String in rows:
		assert(line.length() == P.LANES)
		for ch in line:
			out.append(map[ch])
	return out


## Replaces the sim's generated panels with hand-made ones, starting at [param first_row].
static func install_panels(sim: FoldbackSim, layouts: Array, first_row: int) -> void:
	for panel in sim.panels:
		sim.panel_removed.emit(panel)
	sim.panels.clear()
	var at := first_row
	for layout: Array in layouts:
		var panel := FoldbackPanel.new(at, layout.size(), cells(layout))
		sim.panels.append(panel)
		at += layout.size()
	sim._next_panel_row = at


## Steps the sim exactly [param count] rows.
static func step_rows(sim: FoldbackSim, count: int) -> void:
	for i in count:
		sim.update((1.0 - sim.progress) / sim.speed() + 0.0001)
