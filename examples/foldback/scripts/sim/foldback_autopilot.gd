class_name FoldbackAutopilot
extends RefCounted
## Plays FOLDBACK through the public sim API. Used by headless gameplay tests,
## the benchmark scene and the menu's attract-mode background.
##
## It folds only when its predicted path through the active panel dies and the
## folded orientation survives. [member reaction_rows] limits how far ahead it
## may act, approximating a human who decides late.

## Only act when the active panel is at most this many rows away.
var reaction_rows: float = 3.0


## Folds if that saves the player. Returns true when it folded.
func think(sim: FoldbackSim) -> bool:
	var panel := sim.active_panel()
	if panel == null or not sim.alive:
		return false
	if panel.start_row - sim.position() > reaction_rows:
		return false
	var horizon := panel.end_row() - sim.row
	if not sim.predict_path(horizon)["dies"]:
		return false
	panel.folded = not panel.folded
	var folded_dies: bool = sim.predict_path(horizon)["dies"]
	panel.folded = not panel.folded
	return not folded_dies and sim.fold()
