extends Node
## FOLDBACK game controller: run state machine, input, HUD, persistence.
##
## Rules live in [FoldbackSim], visuals in [FoldbackWorld]. This script only
## wires them to framework services (input, state machine, scores, events,
## scene changes). Pass [code]-- --seed=N[/code] on the command line to replay
## a specific run when reproducing a bug.

const MENU_SCENE := "res://examples/foldback/scenes/menu.tscn"
const DEFAULT_TUNING := preload("res://examples/foldback/data/default_tuning.tres")
## Frame deltas above this are clamped so a hitch can't skip rows unseen.
const MAX_FRAME_DELTA := 0.05
const RESULTS_DELAY := 0.6

@export var tuning: FoldbackTuning = DEFAULT_TUNING

var sim: FoldbackSim
var fsm := OGKStateMachine.new()

var _scores: OGKHighScoreTable
var _tracker: FoldbackAchievementTracker
var _fixed_seed: int = -1

@onready var _world: FoldbackWorld = $World
@onready var _input: OGKOneFingerInput = $Input
@onready var _hud: FoldbackHud = $Hud
@onready var _tutorial: FoldbackTutorial = $Tutorial
@onready var _pause: FoldbackPauseMenu = $Pause
@onready var _results: FoldbackResults = $Results


func _ready() -> void:
	FoldbackSetup.ensure()
	_fixed_seed = _seed_from_args()
	_scores = FoldbackSetup.high_scores()
	_tracker = FoldbackAchievementTracker.new(OGK.events, OGK.achievements)
	sim = FoldbackSim.new(tuning, _next_seed())
	_world.bind(sim)
	sim.score_changed.connect(_hud.set_score)
	sim.died.connect(_on_died)
	sim.panel_folded.connect(func(_p: FoldbackPanel) -> void: OGK.events.emit(FoldbackAchievementTracker.EVENT_FOLD))
	sim.gem_collected.connect(func(_r: int, _l: int) -> void: OGK.events.emit(FoldbackAchievementTracker.EVENT_GEM))
	OGK.achievements.unlocked.connect(_on_achievement)
	_input.tapped.connect(_on_tap)
	_hud.pause_pressed.connect(pause)
	_pause.resumed.connect(resume)
	_pause.quit_requested.connect(_go_to_menu)
	_results.retry_requested.connect(restart)
	_results.menu_requested.connect(_go_to_menu)
	OGK.on_setting(&"reduced_motion", _apply_reduced_motion)
	OGK.on_setting(FoldbackSetup.SETTING_PATH_PREVIEW, func(on: bool) -> void: _world.path_preview_enabled = on)
	_build_states()
	_hud.set_best(_scores.best())
	_hud.set_score(0, 1)
	fsm.start(&"ready" if not OGK.save.get_value(FoldbackSetup.TUTORIAL_KEY, false) else &"playing")


func _exit_tree() -> void:
	if _tracker:
		_tracker.disconnect_from(OGK.events)
	if OGK.achievements.unlocked.is_connected(_on_achievement):
		OGK.achievements.unlocked.disconnect(_on_achievement)


func _process(delta: float) -> void:
	fsm.update(minf(delta, MAX_FRAME_DELTA))


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and fsm.is_in(&"playing"):
		pause()


## Starts a new run immediately (no loading, no fade).
func restart() -> void:
	sim.reset(_next_seed())
	_world.reset_visuals()
	_hud.set_score(0, 1)
	_hud.set_best(_scores.best())
	fsm.transition_to(&"playing")


func pause() -> void:
	if fsm.transition_to(&"paused"):
		get_tree().paused = true


func resume() -> void:
	if fsm.transition_to(&"playing"):
		get_tree().paused = false


func _build_states() -> void:
	fsm.add_state(&"ready", _tutorial.open, Callable(), _on_tutorial_done)
	fsm.add_state(&"playing", _on_play, _tick_playing)
	fsm.add_state(&"paused", _on_paused, Callable(), _pause.close)
	fsm.add_state(&"dead")
	fsm.allow(&"ready", &"playing").allow(&"playing", &"paused").allow(&"paused", &"playing")
	fsm.allow(&"playing", &"dead").allow(&"dead", &"playing")


func _on_play() -> void:
	_results.close()
	_input.enabled = true


func _on_paused() -> void:
	_input.cancel()
	_pause.open()


func _tick_playing(delta: float) -> void:
	sim.update(delta)
	_world.sync()
	_hud.set_combo_time(sim.combo.time_left_ratio(), sim.combo.count > 0)


func _on_tutorial_done() -> void:
	_tutorial.close()
	OGK.save.set_value(FoldbackSetup.TUTORIAL_KEY, true)


func _on_tap(_position: Vector2) -> void:
	match fsm.current:
		&"ready":
			fsm.transition_to(&"playing")
		&"playing":
			sim.fold()


func _on_died(_row: int, _lane: int) -> void:
	fsm.transition_to(&"dead")
	_input.cancel()
	var new_best := _scores.is_new_best(sim.score)
	_scores.submit(sim.score, {"seed": sim.seed_value, "time": snappedf(sim.time, 0.1)})
	var stats := {
		"time": sim.time,
		"gems": sim.gems,
		"clutches": sim.clutches,
		"best_combo": sim.combo.best,
		"seed": sim.seed_value
	}
	OGK.events.emit(FoldbackAchievementTracker.EVENT_RUN_ENDED, stats)
	OGK.flush()
	await get_tree().create_timer(RESULTS_DELAY).timeout
	if not fsm.is_in(&"dead"):
		return
	if new_best:
		OGK.audio.play(&"best")
	_results.show_results(sim.score, new_best, stats)


func _on_achievement(id: StringName, definition: Dictionary) -> void:
	_hud.toast("★ " + tr(String(definition["title"])))
	OGK.events.emit(&"achievement.unlocked", {"id": id})


func _apply_reduced_motion(on: bool) -> void:
	_world.apply_reduced_motion(on)
	for overlay: FoldbackOverlay in [_tutorial, _pause, _results]:
		overlay.reduced_motion = on
	_hud.reduced_motion = on


func _go_to_menu() -> void:
	get_tree().paused = false
	OGK.flush()
	OGK.scenes.change_scene(MENU_SCENE)


func _next_seed() -> int:
	return _fixed_seed if _fixed_seed >= 0 else randi()


static func _seed_from_args() -> int:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			return int(arg.trim_prefix("--seed="))
	return -1
