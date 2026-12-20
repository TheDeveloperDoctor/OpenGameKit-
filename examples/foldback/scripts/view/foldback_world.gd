class_name FoldbackWorld
extends Node2D
## Presents a [FoldbackSim]: panels, player, path preview, effects, camera and
## sound. Owns no rules. Used by the game scene and by the menu's attract mode.

const L := preload("res://examples/foldback/scripts/view/foldback_layout.gd")
const PREVIEW_MIN_ROWS := 6

## Play sounds and haptics (false for the menu background).
@export var feedback_enabled: bool = true

var sim: FoldbackSim
var path_preview_enabled: bool = true

var _views: Dictionary = {}
var _panel_pool: OGKObjectPool
var _panel_counter: int = 0
var _active_view: FoldbackPanelView

@onready var camera: OGKCameraShake2D = $Camera
@onready var _track: FoldbackTrackView = $Track
@onready var _panels: Node2D = $Panels
@onready var _preview: FoldbackPathPreview = $PathPreview
@onready var _player: FoldbackPlayerView = $Player
@onready var _fx: FoldbackFxLayer = $Fx


func _ready() -> void:
	_panel_pool = OGKObjectPool.new(func() -> Node: return FoldbackPanelView.new(), _panels, 6, 24)


## Connects to [param target] and builds views for its current panels.
func bind(target: FoldbackSim) -> void:
	sim = target
	sim.panel_added.connect(_on_panel_added)
	sim.panel_removed.connect(_on_panel_removed)
	sim.panel_folded.connect(_on_panel_folded)
	sim.stepped.connect(_on_stepped)
	sim.shifted.connect(_on_shifted)
	sim.gem_collected.connect(_on_gem)
	sim.shield_collected.connect(_on_shield_collected)
	sim.shield_broken.connect(_on_shield_broken)
	sim.panel_entered.connect(_on_panel_entered)
	sim.panel_cleared.connect(_on_panel_cleared)
	sim.died.connect(_on_died)
	for panel in sim.panels:
		_on_panel_added(panel)
	reset_visuals()


## Call after [method FoldbackSim.reset].
func reset_visuals() -> void:
	_fx.clear()
	camera.stop_shake()
	_player.visible = true
	_player.shielded = false
	_player.clear_trail()
	sync()
	_refresh_highlight()


func apply_reduced_motion(value: bool) -> void:
	camera.shake_enabled = not value
	_fx.reduced_motion = value
	for view: FoldbackPanelView in _views.values():
		view.reduced_motion = value


## Positions player and camera from the sim. Call every frame.
func sync() -> void:
	var pos := sim.position()
	var t := smoothstep(0.0, 1.0, sim.progress)
	var x := lerpf(L.lane_x(sim.lane), L.lane_x(sim.next_lane), t)
	_player.move_to(Vector2(x, L.row_y(pos)))
	var visible_height := get_viewport_rect().size.y
	camera.position = Vector2(0.0, L.row_y(pos) - visible_height * L.PLAYER_SCREEN_OFFSET)
	_track.follow(camera.position.y)


func _on_panel_added(panel: FoldbackPanel) -> void:
	var view := _panel_pool.acquire() as FoldbackPanelView
	view.reduced_motion = _fx.reduced_motion
	view.setup(panel, _panel_counter)
	_panel_counter += 1
	_views[panel.get_instance_id()] = view


func _on_panel_removed(panel: FoldbackPanel) -> void:
	var id := panel.get_instance_id()
	if not _views.has(id):
		return
	var view: FoldbackPanelView = _views[id]
	_views.erase(id)
	if view == _active_view:
		_active_view = null
	_panel_pool.release(view)


func _on_panel_folded(panel: FoldbackPanel) -> void:
	var view: FoldbackPanelView = _views.get(panel.get_instance_id())
	if view:
		view.show_fold()
	_fx.burst(&"fold", Vector2(0.0, L.row_y(panel.start_row)))
	_feedback(&"fold", 10, 0.06)
	_update_preview()


func _on_stepped(_row: int, _lane: int, _from: int) -> void:
	_refresh_highlight()
	_update_preview()


func _on_shifted(_row: int, _from: int, _to: int) -> void:
	_feedback(&"shift", 0, 0.05)


func _on_gem(row: int, lane: int) -> void:
	_refresh_row(row)
	var at := L.cell_position(lane, row)
	_fx.burst(&"gem", at)
	_fx.popup("+%d" % (sim.tuning.points_gem * sim.combo.multiplier()), at, L.COLOR_GEM)
	_feedback(&"gem", 8, 0.03)


func _on_shield_collected(row: int, lane: int) -> void:
	_refresh_row(row)
	_player.shielded = true
	_fx.burst(&"shield", L.cell_position(lane, row))
	_fx.popup(tr("POPUP_SHIELD"), L.cell_position(lane, row), L.COLOR_SHIELD)
	_feedback(&"shield", 12, 0.0)


func _on_shield_broken(row: int, lane: int) -> void:
	_player.shielded = false
	_fx.burst(&"shield", L.cell_position(lane, row))
	camera.add_trauma(0.45)
	_feedback(&"shield_break", 40, 0.0)


func _on_panel_entered(panel: FoldbackPanel, _decided: bool, clutch: bool) -> void:
	if not clutch:
		return
	_fx.popup(tr("POPUP_CLUTCH"), L.cell_position(1.5, panel.start_row), L.COLOR_ACTIVE)
	camera.add_trauma(0.18)
	_feedback(&"clutch", 15, 0.0)


func _on_panel_cleared(panel: FoldbackPanel, perfect: bool) -> void:
	var view: FoldbackPanelView = _views.get(panel.get_instance_id())
	if view:
		view.set_passed()
	if perfect:
		_fx.popup(tr("POPUP_PERFECT"), L.cell_position(1.5, panel.end_row()), L.COLOR_GEM)


func _on_died(row: int, lane: int) -> void:
	_player.visible = false
	_player.clear_trail()
	_preview.show_path({"cells": [], "dies": false})
	_fx.burst(&"death", L.cell_position(lane, row))
	camera.add_trauma(0.8)
	_feedback(&"death", 60, 0.0)


func _refresh_highlight() -> void:
	var active := sim.active_panel()
	var view: FoldbackPanelView = _views.get(active.get_instance_id()) if active else null
	if view == _active_view:
		return
	if _active_view:
		_active_view.set_active(false)
	_active_view = view
	if view:
		view.set_active(true)


func _update_preview() -> void:
	if not path_preview_enabled or not sim.alive:
		_preview.show_path({"cells": [], "dies": false})
		return
	var active := sim.active_panel()
	var horizon := maxi(PREVIEW_MIN_ROWS, active.end_row() - sim.row) if active else PREVIEW_MIN_ROWS
	_preview.show_path(sim.predict_path(horizon))


func _refresh_row(row: int) -> void:
	var panel := sim.panel_at_row(row)
	var view: FoldbackPanelView = _views.get(panel.get_instance_id()) if panel else null
	if view:
		view.refresh()


func _feedback(sound: StringName, haptic_ms: int, pitch_jitter: float) -> void:
	if not feedback_enabled:
		return
	OGK.audio.play(sound, pitch_jitter)
	if haptic_ms > 0:
		OGK.haptic(haptic_ms)
