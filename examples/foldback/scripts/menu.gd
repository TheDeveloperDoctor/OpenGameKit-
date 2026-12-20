extends Node
## Main menu with an attract-mode background: the real game running on
## autopilot behind the buttons, using the same sim and views as gameplay.

const GAME_SCENE := "res://examples/foldback/scenes/game.tscn"
const DEFAULT_TUNING := preload("res://examples/foldback/data/default_tuning.tres")
const ATTRACT_SEED := 2026

var _sim: FoldbackSim
var _pilot := FoldbackAutopilot.new()
var _menu: Control
var _sub_panel: Control

@onready var _world: FoldbackWorld = $World
@onready var _ui: Control = $UI/Root


func _ready() -> void:
	FoldbackSetup.ensure()
	_sim = FoldbackSim.new(DEFAULT_TUNING, ATTRACT_SEED)
	_sim.died.connect(func(_r: int, _l: int) -> void: _restart_attract())
	_world.bind(_sim)
	_world.path_preview_enabled = false
	OGK.on_setting(&"reduced_motion", _world.apply_reduced_motion)
	_ui.theme = FoldbackSetup.theme()
	_menu = _build_menu()
	_ui.add_child(_menu)
	OGKUIKit.fade_in(_menu, 0.3, OGK.reduced_motion())
	OGKUIKit.focus_first(_menu)


func _process(delta: float) -> void:
	_pilot.think(_sim)
	_sim.update(minf(delta, 0.05))
	_world.sync()


func _restart_attract() -> void:
	_sim.reset(_sim.seed_value + 1)
	_world.reset_visuals()


func _build_menu() -> Control:
	var title := OGKUIKit.label("GAME_TITLE", 96, FoldbackLayout.COLOR_ACTIVE)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	var best := OGKUIKit.label(tr("MENU_BEST") % FoldbackSetup.high_scores().best(), 34, FoldbackLayout.COLOR_GEM)
	var trophies := (
		"%s  %d/%d" % [tr("MENU_ACHIEVEMENTS"), OGK.achievements.unlocked_count(), OGK.achievements.defined_count()]
	)
	var footer := OGKUIKit.label("MENU_FOOTER", 22, Color(1, 1, 1, 0.45))
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 60)
	var items: Array[Control] = [
		title,
		best,
		spacer,
		OGKUIKit.button("MENU_PLAY", _play),
		OGKUIKit.button("MENU_SETTINGS", _open_settings),
		OGKUIKit.button(trophies, _open_achievements),
		footer,
	]
	return OGKUIKit.centered_column(items)


func _play() -> void:
	OGK.audio.play(&"ui")
	OGK.scenes.change_scene(GAME_SCENE)


func _open_settings() -> void:
	OGK.audio.play(&"ui")
	var panel := OGKSettingsPanel.new()
	panel.setup(OGK.settings)
	panel.closed.connect(_close_sub_panel)
	_show_sub_panel(panel)


func _open_achievements() -> void:
	OGK.audio.play(&"ui")
	var panel := PanelContainer.new()
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(560, 0)
	panel.add_child(column)
	column.add_child(OGKUIKit.label("ACH_TITLE", 44))
	for a in OGK.achievements.all():
		var mark := "★ " if a["unlocked"] else "☆ "
		var line := OGKUIKit.label(
			"%s%s — %s (%d/%d)" % [mark, tr(a["title"]), tr(a["description"]), a["progress"], a["target"]], 24
		)
		line.modulate.a = 1.0 if a["unlocked"] else 0.6
		column.add_child(line)
	column.add_child(OGKUIKit.button("UI_BACK", _close_sub_panel))
	_show_sub_panel(panel)


func _show_sub_panel(panel: Control) -> void:
	_menu.visible = false
	var holder := CenterContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(panel)
	_ui.add_child(holder)
	_sub_panel = holder
	OGKUIKit.focus_first(holder)


func _close_sub_panel() -> void:
	OGK.audio.play(&"ui")
	OGK.flush()
	if _sub_panel:
		_sub_panel.queue_free()
		_sub_panel = null
	_menu.queue_free()
	_menu = _build_menu()
	_ui.add_child(_menu)
	OGKUIKit.focus_first(_menu)
