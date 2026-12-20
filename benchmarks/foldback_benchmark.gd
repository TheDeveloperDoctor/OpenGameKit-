extends Node
## Benchmarks FOLDBACK and core framework systems. Launched by `ogk benchmark`:
## [codeblock]
## godot --headless --path . res://benchmarks/foldback_benchmark.tscn -- \
##     --report=/abs/out.json [--frames=1800] [--seed=7]
## [/codeblock]
## Measures (1) the real game scene played by the autopilot for N frames with a
## fixed 1/60 s simulation step, timing each frame's CPU cost, and (2) pure-logic
## micro-benchmarks. Headless runs exclude GPU rendering: numbers describe CPU
## cost on this machine, not on-device FPS. See docs/benchmarks.md.

const GAME_SCENE := "res://examples/foldback/scenes/game.tscn"
const TUNING := preload("res://examples/foldback/data/default_tuning.tres")
const DT := 1.0 / 60.0

var _frames: int = 1800
var _seed: int = 7
var _report_path: String = ""


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--frames="):
			_frames = maxi(int(arg.trim_prefix("--frames=")), 60)
		elif arg.begins_with("--seed="):
			_seed = int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--report="):
			_report_path = arg.trim_prefix("--report=")
	var report := {
		"tool": "ogk-benchmark",
		"environment": _environment(),
		"config": {"frames": _frames, "seed": _seed, "sim_step": DT},
		"game_scene": await _bench_game_scene(),
		"micro":
		{
			"panel_generation": _bench_generator(),
			"sim_steps": _bench_sim(),
			"object_pool": _bench_pool(),
			"save_store_roundtrip": _bench_save(),
		},
	}
	var text := JSON.stringify(report, "  ")
	if not _report_path.is_empty():
		var file := FileAccess.open(_report_path, FileAccess.WRITE)
		if file:
			file.store_string(text)
	print(text)  # ogk-ignore: GD004
	get_tree().quit()


func _environment() -> Dictionary:
	return {
		"godot": Engine.get_version_info()["string"],
		"os": OS.get_name(),
		"cpu": OS.get_processor_name(),
		"cores": OS.get_processor_count(),
		"display_driver": DisplayServer.get_name(),
		"rendering_method": RenderingServer.get_current_rendering_method(),
		"debug_build": OS.is_debug_build(),
	}


func _bench_game_scene() -> Dictionary:
	var game := (load(GAME_SCENE) as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	game.set_process(false)
	var fsm: OGKStateMachine = game.get("fsm")
	if fsm.is_in(&"ready"):
		game.call("_on_tap", Vector2.ZERO)
	var sim: FoldbackSim = game.get("sim")
	sim.reset(_seed)
	var pilot := FoldbackAutopilot.new()
	var perf := OGKPerfMonitor.new(_frames)
	var deaths := 0
	var max_nodes := 0
	for i in _frames:
		var start := Time.get_ticks_usec()
		pilot.think(sim)
		game.call("_process", DT)
		if not sim.alive:
			deaths += 1
			game.call("restart")
		perf.add_sample((Time.get_ticks_usec() - start) / 1000.0)
		max_nodes = maxi(max_nodes, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
		await get_tree().process_frame
	var result := perf.summary()
	result.erase("avg_fps")  # meaningless without rendering; report CPU ms only
	result["rows_travelled"] = sim.row
	result["autopilot_deaths"] = deaths
	result["max_nodes"] = max_nodes
	result["note"] = "CPU ms of game logic + view updates per simulated frame; excludes GPU rendering"
	game.queue_free()
	return result


func _bench_generator() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	var gen := FoldbackPanelGenerator.new(rng, TUNING)
	var count := 2000
	var start := Time.get_ticks_usec()
	for i in count:
		gen.generate(i * 6, float(i % 11) / 10.0)
	return _rate(count, Time.get_ticks_usec() - start, "panels")


func _bench_sim() -> Dictionary:
	var sim := FoldbackSim.new(TUNING, _seed)
	var pilot := FoldbackAutopilot.new()
	var frames := 60 * 120
	var start := Time.get_ticks_usec()
	for i in frames:
		pilot.think(sim)
		sim.update(DT)
		if not sim.alive:
			sim.reset(sim.seed_value + 1)
	return _rate(frames, Time.get_ticks_usec() - start, "frames")


func _bench_pool() -> Dictionary:
	var pool := OGKObjectPool.new(func() -> Node: return Node2D.new(), self, 32, 64)
	var cycles := 20000
	var start := Time.get_ticks_usec()
	for i in cycles:
		pool.release(pool.acquire())
	var result := _rate(cycles, Time.get_ticks_usec() - start, "acquire_release_cycles")
	pool.release_all()
	return result


func _bench_save() -> Dictionary:
	var store := OGKSaveStore.new("user://ogk_benchmark_save.json")
	for i in 200:
		store.set_value("key_%d" % i, {"score": i, "name": "entry %d" % i})
	var rounds := 50
	var start := Time.get_ticks_usec()
	for i in rounds:
		store.save_data()
		store.load_data()
	DirAccess.remove_absolute("user://ogk_benchmark_save.json")
	return _rate(rounds, Time.get_ticks_usec() - start, "roundtrips_200_keys")


static func _rate(count: int, usec: int, unit: String) -> Dictionary:
	var seconds := maxf(usec / 1_000_000.0, 0.000001)
	return {
		"unit": unit,
		"count": count,
		"total_ms": usec / 1000.0,
		"per_second": count / seconds,
		"us_each": float(usec) / count
	}
