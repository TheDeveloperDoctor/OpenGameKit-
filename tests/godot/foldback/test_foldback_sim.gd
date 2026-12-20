extends OGKTestCase

const U := preload("res://tests/godot/foldback/foldback_test_utils.gd")
const P := preload("res://examples/foldback/scripts/sim/foldback_panel.gd")


func _sim(seed_value: int = 1) -> FoldbackSim:
	return FoldbackSim.new(U.tuning(), seed_value)


func test_reset_generates_panels_ahead() -> void:
	var sim := _sim()
	assert_true(sim.panels.size() > 0)
	assert_eq(sim.panels[0].start_row, U.tuning().lead_in_rows)
	assert_true(sim.alive)
	assert_eq(sim.lane, FoldbackSim.START_LANE)


func test_update_advances_rows_by_speed() -> void:
	var sim := _sim()
	U.install_panels(sim, [["....", "....", "...."]], 3)
	sim.update(1.0 / sim.speed() * 2.5)
	assert_eq(sim.row, 2)
	assert_between(sim.progress, 0.4, 0.6)


func test_hazard_kills_player() -> void:
	var sim := _sim()
	U.install_panels(sim, [["....", ".X..", "...."]], 1)
	var deaths := watch(sim.died)
	U.step_rows(sim, 3)
	assert_false(sim.alive)
	assert_eq(deaths, [[2, 1]])


func test_fold_only_affects_next_unentered_panel() -> void:
	var sim := _sim()
	U.install_panels(sim, [["....", "X..."], ["....", "X..."]], 1)
	assert_true(sim.fold())
	assert_true(sim.panels[0].folded)
	U.step_rows(sim, 1)
	assert_true(sim.fold())
	assert_true(sim.panels[0].folded, "entered panel is locked as it was")
	assert_true(sim.panels[1].folded)


func test_arrow_shifts_lane_on_next_row() -> void:
	var sim := _sim()
	U.install_panels(sim, [["....", ".<..", "....", "...."]], 1)
	var shifts := watch(sim.shifted)
	U.step_rows(sim, 2)
	assert_eq(sim.lane, 1)
	assert_eq(sim.next_lane, 0)
	U.step_rows(sim, 1)
	assert_eq(sim.lane, 0)
	assert_eq(shifts, [[2, 1, 0]])


func test_folding_flips_arrow_direction_for_player() -> void:
	var sim := _sim()
	U.install_panels(sim, [["....", "..<.", "...."], ["....", "..<.", "...."]], 1)
	U.step_rows(sim, 3)
	assert_eq(sim.lane, 1, "unfolded: lane 1 has no arrow")
	sim.fold()
	U.step_rows(sim, 3)
	assert_eq(sim.lane, 2, "folded: the lane-2 arrow mirrors into lane 1 and points right")


func test_gem_collection_scores_with_multiplier() -> void:
	var sim := _sim()
	U.install_panels(sim, [["....", ".G..", "...."]], 1)
	U.step_rows(sim, 2)
	assert_eq(sim.gems, 1)
	assert_eq(sim.combo.count, 1)
	var tuning := U.tuning()
	assert_eq(sim.score, tuning.points_row * 2 + tuning.points_gem)
	assert_eq(sim.cell_at(2, 1), P.EMPTY, "gem is consumed")


func test_shield_absorbs_one_hazard() -> void:
	var sim := _sim()
	U.install_panels(sim, [["....", ".S..", ".X..", ".X.."]], 1)
	var broken := watch(sim.shield_broken)
	U.step_rows(sim, 3)
	assert_true(sim.alive)
	assert_eq(broken.size(), 1)
	U.step_rows(sim, 1)
	assert_false(sim.alive)


func test_late_necessary_fold_counts_as_clutch() -> void:
	var sim := _sim()
	U.install_panels(sim, [["....", "...."], ["....", ".X..", "...."]], 1)
	U.step_rows(sim, 2)
	sim.fold()
	var entries := watch(sim.panel_entered)
	U.step_rows(sim, 1)
	assert_eq(sim.clutches, 1)
	assert_eq(entries[0][1], true, "decided")
	assert_eq(entries[0][2], true, "clutch")
	U.step_rows(sim, 2)
	assert_true(sim.alive)


func test_early_fold_is_not_clutch() -> void:
	var sim := _sim()
	U.install_panels(sim, [["....", "....", "....", "...."], ["....", ".X..", "...."]], 1)
	U.step_rows(sim, 1)
	sim.fold()
	assert_true(sim.panels[1].folded)
	U.step_rows(sim, 6)
	assert_true(sim.alive)
	assert_eq(sim.clutches, 0)


func test_missing_reachable_gems_breaks_combo() -> void:
	var sim := _sim()
	U.install_panels(sim, [["....", ".G.."], ["....", "..G.", "...."], ["....", "....", "...."]], 1)
	U.step_rows(sim, 2)
	assert_eq(sim.combo.count, 1)
	U.step_rows(sim, 4)
	assert_eq(sim.combo.count, 0, "gem in panel 2 was reachable by folding")


func test_predict_path_stops_at_hazard() -> void:
	var sim := _sim()
	U.install_panels(sim, [["....", "....", ".X.."]], 1)
	var path := sim.predict_path(6)
	assert_true(path["dies"])
	assert_eq((path["cells"] as Array).back(), Vector2i(1, 3))
	sim.fold()
	assert_false(sim.predict_path(6)["dies"], "folding moves the spike to lane 2")


func test_same_seed_and_inputs_replay_identically() -> void:
	var a := _sim(42)
	var b := _sim(42)
	var pilot := FoldbackAutopilot.new()
	for i in 600:
		pilot.think(a)
		pilot.think(b)
		a.update(1.0 / 60.0)
		b.update(1.0 / 60.0)
	assert_eq(a.score, b.score)
	assert_eq(a.row, b.row)
	assert_eq(a.folds, b.folds)


func test_no_folds_after_death() -> void:
	var sim := _sim()
	U.install_panels(sim, [[".X.."]], 1)
	U.step_rows(sim, 1)
	assert_false(sim.fold())
