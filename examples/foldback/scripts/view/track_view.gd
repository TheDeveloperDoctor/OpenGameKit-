class_name FoldbackTrackView
extends Node2D
## Side rails and faint row lines. Drawn once; the node snaps along with the
## camera in whole-row steps, so the pattern looks infinite at zero redraw cost.

const L := preload("res://examples/foldback/scripts/view/foldback_layout.gd")
const EXTENT_ROWS := 14


func follow(camera_y: float) -> void:
	position.y = snappedf(camera_y, L.ROW_HEIGHT)


func _draw() -> void:
	var extent := EXTENT_ROWS * L.ROW_HEIGHT
	for r in range(-EXTENT_ROWS, EXTENT_ROWS + 1):
		var y := r * L.ROW_HEIGHT + L.ROW_HEIGHT * 0.5
		draw_line(Vector2(-L.TRACK_HALF_WIDTH, y), Vector2(L.TRACK_HALF_WIDTH, y), L.COLOR_GRID, 2.0)
	for side: float in [-1.0, 1.0]:
		var x := side * (L.TRACK_HALF_WIDTH + 10.0)
		draw_line(Vector2(x, -extent), Vector2(x, extent), L.COLOR_RAIL, 4.0)
