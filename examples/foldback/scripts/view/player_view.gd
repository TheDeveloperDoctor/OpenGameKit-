class_name FoldbackPlayerView
extends Node2D
## The player orb with glow, shield ring and a fading trail.

const L := preload("res://examples/foldback/scripts/view/foldback_layout.gd")
const RADIUS := 22.0
const TRAIL_POINTS := 14

var shielded: bool = false:
	set(value):
		if shielded != value:
			shielded = value
			queue_redraw()

var _trail: Line2D


func _ready() -> void:
	_trail = Line2D.new()
	_trail.top_level = true
	_trail.width = RADIUS * 1.4
	_trail.joint_mode = Line2D.LINE_JOINT_ROUND
	_trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0))
	curve.add_point(Vector2(1, 1))
	_trail.width_curve = curve
	var gradient := Gradient.new()
	gradient.set_color(0, Color(L.COLOR_ACTIVE, 0.0))
	gradient.set_color(1, Color(L.COLOR_ACTIVE, 0.45))
	_trail.gradient = gradient
	add_child(_trail)


## Moves the orb and records a trail point.
func move_to(world_position: Vector2) -> void:
	position = world_position
	_trail.add_point(world_position)
	while _trail.get_point_count() > TRAIL_POINTS:
		_trail.remove_point(0)


func clear_trail() -> void:
	_trail.clear_points()


func _draw() -> void:
	for i in 3:
		draw_circle(Vector2.ZERO, RADIUS * (2.2 - i * 0.4), Color(L.COLOR_ACTIVE, 0.06 + i * 0.04))
	draw_circle(Vector2.ZERO, RADIUS, L.COLOR_PLAYER)
	if shielded:
		draw_arc(Vector2.ZERO, RADIUS * 1.7, 0.0, TAU, 32, L.COLOR_SHIELD, 5.0, true)
