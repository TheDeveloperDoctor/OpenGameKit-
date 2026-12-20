class_name FoldbackPanelView
extends Node2D
## Draws one [FoldbackPanel] in its base orientation.
##
## Folding is shown by flipping [member Node2D.scale].x between 1 and -1 around
## the track centre: a negative scale mirrors lanes *and* arrow shapes exactly
## like the logical mirror, so visuals can never disagree with the rules.
## Redraws only when the panel changes (no per-frame drawing).

const L := preload("res://examples/foldback/scripts/view/foldback_layout.gd")
const P := preload("res://examples/foldback/scripts/sim/foldback_panel.gd")
const FLIP_SECONDS := 0.14
const CELL_INSET := 18.0

var panel: FoldbackPanel
var reduced_motion: bool = false

var _active: bool = false
var _tween: Tween


func setup(target: FoldbackPanel, index_parity: int) -> void:
	panel = target
	position = Vector2(0.0, L.row_y(panel.start_row))
	scale = Vector2(-1.0 if panel.folded else 1.0, 1.0)
	modulate = Color.WHITE
	set_meta(&"parity", index_parity)
	_active = false
	queue_redraw()


func on_pool_release() -> void:
	if _tween:
		_tween.kill()
	panel = null


## Highlights the panel a tap would fold.
func set_active(value: bool) -> void:
	if _active == value:
		return
	_active = value
	queue_redraw()


## Dims panels the player has already passed.
func set_passed() -> void:
	modulate = Color(1, 1, 1, 0.55)


## Animates to the panel's current orientation (paper flip).
func show_fold() -> void:
	var target := -1.0 if panel.folded else 1.0
	if _tween:
		_tween.kill()
	if reduced_motion:
		scale = Vector2(target, 1.0)
		return
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "scale", Vector2(target, 1.06), FLIP_SECONDS)
	_tween.tween_property(self, "scale:y", 1.0, FLIP_SECONDS * 0.6)


## Call after a cell was consumed (gem/shield picked up).
func refresh() -> void:
	queue_redraw()


func _draw() -> void:
	if panel == null:
		return
	var top := L.row_y(panel.rows - 1) - L.ROW_HEIGHT * 0.5
	var height := panel.rows * L.ROW_HEIGHT
	var base := L.COLOR_PANEL_A if int(get_meta(&"parity", 0)) % 2 == 0 else L.COLOR_PANEL_B
	draw_rect(Rect2(-L.TRACK_HALF_WIDTH, top, L.TRACK_HALF_WIDTH * 2.0, height), base)
	if _active:
		draw_rect(Rect2(-L.TRACK_HALF_WIDTH, top, L.TRACK_HALF_WIDTH * 2.0, height), Color(L.COLOR_ACTIVE, 0.07))
		draw_rect(
			Rect2(-L.TRACK_HALF_WIDTH, top, L.TRACK_HALF_WIDTH * 2.0, height), Color(L.COLOR_ACTIVE, 0.8), false, 4.0
		)
		_draw_crease(top, height)
	draw_line(
		Vector2(-L.TRACK_HALF_WIDTH, L.ROW_HEIGHT * 0.5),
		Vector2(L.TRACK_HALF_WIDTH, L.ROW_HEIGHT * 0.5),
		Color(1, 1, 1, 0.12),
		2.0
	)
	for r in panel.rows:
		for lane in P.LANES:
			_draw_cell(panel.cells[r * P.LANES + lane], L.cell_position(lane, r))


func _draw_crease(top: float, height: float) -> void:
	var dash := 14.0
	var y := top
	while y < top + height:
		draw_line(Vector2(0, y), Vector2(0, minf(y + dash, top + height)), Color(L.COLOR_ACTIVE, 0.6), 3.0)
		y += dash * 2.0


func _draw_cell(cell: int, at: Vector2) -> void:
	var half := L.LANE_WIDTH * 0.5 - CELL_INSET
	match cell:
		P.HAZARD:
			_draw_spikes(at, half)
		P.GEM:
			var gem := PackedVector2Array(
				[
					at + Vector2(0, -half * 0.7),
					at + Vector2(half * 0.5, 0),
					at + Vector2(0, half * 0.7),
					at + Vector2(-half * 0.5, 0)
				]
			)
			draw_colored_polygon(gem, L.COLOR_GEM)
		P.SHIFT_LEFT, P.SHIFT_RIGHT:
			_draw_arrow(at, half, -1.0 if cell == P.SHIFT_LEFT else 1.0)
		P.SHIELD:
			draw_arc(at, half * 0.55, 0.0, TAU, 24, L.COLOR_SHIELD, 6.0, true)
			draw_circle(at, half * 0.2, L.COLOR_SHIELD)


func _draw_spikes(at: Vector2, half: float) -> void:
	draw_rect(Rect2(at - Vector2(half, half * 0.8), Vector2(half * 2.0, half * 1.6)), Color(L.COLOR_HAZARD, 0.18))
	var width := half * 2.0 / 3.0
	for i in 3:
		var left := at.x - half + i * width
		var spike := PackedVector2Array(
			[
				Vector2(left, at.y + half * 0.6),
				Vector2(left + width * 0.5, at.y - half * 0.6),
				Vector2(left + width, at.y + half * 0.6)
			]
		)
		draw_colored_polygon(spike, L.COLOR_HAZARD)


func _draw_arrow(at: Vector2, half: float, direction: float) -> void:
	for offset: float in [-0.35, 0.25]:
		var tip := at + Vector2(direction * half * (offset + 0.45), 0)
		var points := PackedVector2Array(
			[
				tip + Vector2(-direction * half * 0.4, -half * 0.5),
				tip,
				tip + Vector2(-direction * half * 0.4, half * 0.5)
			]
		)
		draw_polyline(points, L.COLOR_ARROW, 9.0, true)
