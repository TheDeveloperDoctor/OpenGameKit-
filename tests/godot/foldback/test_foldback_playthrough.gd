extends OGKTestCase
## Headless gameplay tests: whole runs driven through the public sim API.

const U := preload("res://tests/godot/foldback/foldback_test_utils.gd")
const DT := 1.0 / 60.0
const SEEDS := [1, 2, 3, 4, 5, 6, 7, 8]


func _run(seed_value: int, seconds: float, pilot: FoldbackAutopilot) -> FoldbackSim:
	var sim := FoldbackSim.new(U.tuning(), seed_value)
	var frames := int(seconds / DT)
	for i in frames:
		if pilot:
			pilot.think(sim)
		sim.update(DT)
		if not sim.alive:
			break
	return sim


func test_attentive_player_can_survive_full_run() -> void:
	# Fairness: a player who always folds correctly survives 90 s on every seed.
	var pilot := FoldbackAutopilot.new()
	for seed_value: int in SEEDS:
		var sim := _run(seed_value, 90.0, pilot)
		assert_true(sim.alive, "seed %d died at row %d (t=%.1fs)" % [seed_value, sim.row, sim.time])


func test_idle_player_dies_quickly() -> void:
	# Challenge: never folding loses within the target 15–90 s window, usually far sooner.
	var total_time := 0.0
	for seed_value: int in SEEDS:
		var sim := _run(seed_value, 90.0, null)
		assert_false(sim.alive, "seed %d survived without input" % seed_value)
		total_time += sim.time
	var average := total_time / SEEDS.size()
	assert_between(average, 2.0, 30.0, "average idle survival %.1fs" % average)


func test_late_deciding_player_earns_clutches() -> void:
	var pilot := FoldbackAutopilot.new()
	pilot.reaction_rows = 1.0
	var sim := _run(11, 40.0, pilot)
	assert_true(sim.clutches > 0, "late folds should register as clutch")


func test_runs_reach_max_difficulty_within_ninety_seconds() -> void:
	var sim := _run(3, 90.0, FoldbackAutopilot.new())
	assert_near(sim.level(), 1.0, 0.001)
	assert_near(sim.speed(), U.tuning().speed_hard, 0.001)
