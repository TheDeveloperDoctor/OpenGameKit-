extends OGKTestCase
## End-to-end: the real game scene, driven frame by frame with a fixed delta.

const GAME_SCENE := "res://examples/foldback/scenes/game.tscn"
const DT := 1.0 / 60.0

var _game: Node


func before_each() -> void:
	_game = (load(GAME_SCENE) as PackedScene).instantiate()
	add_child(_game)
	await wait_frames(1)
	_game.set_process(false)


func after_each() -> void:
	get_tree().paused = false
	_game.queue_free()
	await wait_frames(1)


func _frames(count: int, pilot: FoldbackAutopilot = null) -> void:
	var sim: FoldbackSim = _game.get("sim")
	for i in count:
		if pilot:
			pilot.think(sim)
		_game._process(DT)


func _fsm() -> OGKStateMachine:
	return _game.get("fsm")


func _start() -> void:
	if _fsm().is_in(&"ready"):
		_game._on_tap(Vector2.ZERO)


func test_first_tap_starts_and_next_tap_folds() -> void:
	_start()
	assert_true(_fsm().is_in(&"playing"))
	var sim: FoldbackSim = _game.get("sim")
	_game._on_tap(Vector2.ZERO)
	assert_eq(sim.folds, 1)
	assert_true(sim.active_panel().folded)


func test_play_scores_and_moves_camera() -> void:
	_start()
	_frames(180, FoldbackAutopilot.new())
	var sim: FoldbackSim = _game.get("sim")
	assert_true(sim.alive)
	assert_true(sim.row > 3)
	assert_true(sim.score > 0)
	var camera: Camera2D = _game.get_node("World/Camera")
	assert_true(camera.position.y < 0.0, "camera follows the player upward")


func test_death_shows_results_and_retry_restarts_instantly() -> void:
	_start()
	var sim: FoldbackSim = _game.get("sim")
	var guard := 0
	while sim.alive and guard < 90 * 60:
		_frames(1)
		guard += 1
	assert_false(sim.alive, "idle run should end")
	assert_true(_fsm().is_in(&"dead"))
	await get_tree().create_timer(0.75).timeout
	var results: CanvasLayer = _game.get_node("Results")
	assert_true(results.visible, "results shown after death")
	_game.restart()
	assert_true(_fsm().is_in(&"playing"))
	assert_true(sim.alive)
	assert_eq(sim.score, 0)
	assert_false(results.visible)


func test_pause_and_resume() -> void:
	_start()
	_game.pause()
	assert_true(get_tree().paused)
	assert_true((_game.get_node("Pause") as CanvasLayer).visible)
	_game.resume()
	assert_false(get_tree().paused)
	assert_true(_fsm().is_in(&"playing"))


func test_menu_scene_runs_attract_mode() -> void:
	var menu := (load("res://examples/foldback/scenes/menu.tscn") as PackedScene).instantiate()
	add_child(menu)
	await wait_frames(1)
	menu.set_process(false)
	for i in 120:
		menu._process(DT)
	var world: FoldbackWorld = menu.get_node("World")
	assert_true(world.sim.row > 0, "autopilot advances in the menu background")
	menu.queue_free()
