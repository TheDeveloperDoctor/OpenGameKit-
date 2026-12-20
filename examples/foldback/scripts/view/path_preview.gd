class_name FoldbackPathPreview
extends Node2D
## Dotted line showing where the player will go if they do nothing.
## Turns red with an X where that path hits a spike. This is what makes the
## rules readable in seconds: tap, and watch the path move out of danger.
## Updated on sim events (step/fold), never per frame.

const L := preload("res://examples/foldback/scripts/view/foldback_layout.gd")
const DOT_RADIUS := 7.0
const DOTS_PER_ROW := 3

var _cells: Array[Vector2i] = []
var _dies: bool = false


func show_path(path: Dictionary) -> void:
	_cells.assign(path["cells"])
	_dies = path["dies"]
	queue_redraw()


func _draw() -> void:
	if _cells.size() < 2:
		return
	var color := Color(L.COLOR_HAZARD, 0.8) if _dies else Color(1, 1, 1, 0.35)
	for i in range(1, _cells.size()):
		var from := L.cell_position(_cells[i - 1].x, _cells[i - 1].y)
		var to := L.cell_position(_cells[i].x, _cells[i].y)
		for d in DOTS_PER_ROW:
			draw_circle(from.lerp(to, float(d + 1) / (DOTS_PER_ROW + 1)), DOT_RADIUS, color)
	if _dies:
		var end := L.cell_position(_cells.back().x, _cells.back().y)
		var size := 26.0
		draw_line(end + Vector2(-size, -size), end + Vector2(size, size), L.COLOR_HAZARD, 8.0)
		draw_line(end + Vector2(-size, size), end + Vector2(size, -size), L.COLOR_HAZARD, 8.0)
