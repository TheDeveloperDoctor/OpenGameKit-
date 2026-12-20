extends OGKTestCase

const U := preload("res://tests/godot/foldback/foldback_test_utils.gd")
const P := preload("res://examples/foldback/scripts/sim/foldback_panel.gd")


func test_mirror_swaps_lanes_and_arrows() -> void:
	var panel := P.new(0, 1, U.cells(["XG.>"]))
	assert_eq(panel.cell_at(0, 0), P.HAZARD)
	assert_eq(panel.cell_at(0, 3), P.SHIFT_RIGHT)
	panel.fold(2.0)
	assert_eq(panel.cell_at(0, 0), P.SHIFT_LEFT)
	assert_eq(panel.cell_at(0, 3), P.HAZARD)
	assert_eq(panel.cell_at(0, 2), P.GEM)
	assert_eq(panel.cell_at(0, 1), P.EMPTY)


func test_every_lane_changes_under_mirror() -> void:
	for lane in P.LANES:
		assert_ne(P.mirror_lane(lane), lane, "lane %d must not be its own mirror" % lane)


func test_fold_records_distance_and_count() -> void:
	var panel := P.new(0, 1, U.cells(["...."]))
	panel.fold(0.5)
	panel.fold(0.25)
	assert_false(panel.folded)
	assert_eq(panel.fold_count, 2)
	assert_near(panel.last_fold_distance, 0.25)


func test_consume_respects_orientation() -> void:
	var panel := P.new(0, 1, U.cells(["G..."]))
	panel.fold(1.0)
	assert_eq(panel.cell_at(0, 3), P.GEM)
	panel.consume(0, 3)
	panel.fold(1.0)
	assert_eq(panel.cell_at(0, 0), P.EMPTY)


func test_gem_total_counted() -> void:
	assert_eq(P.new(0, 2, U.cells(["G..G", "...G"])).gem_total, 3)


func test_step_lane_blocks_at_walls() -> void:
	assert_eq(P.step_lane(P.SHIFT_LEFT, 0), 0)
	assert_eq(P.step_lane(P.SHIFT_RIGHT, 3), 3)
	assert_eq(P.step_lane(P.SHIFT_RIGHT, 0), 1)
	assert_eq(P.step_lane(P.GEM, 1), 1)


func test_simulate_follows_arrows_and_detects_death() -> void:
	var cells := U.cells(["....", ".>..", "..G.", "X..."])
	var result := P.simulate(cells, 4, 1, false)
	assert_true(result["alive"])
	assert_eq(result["exit_lane"], 2)
	assert_eq(result["gems"], 1)
	assert_eq(result["path"], PackedInt32Array([1, 1, 2, 2]))
	assert_false(P.simulate(cells, 4, 0, false)["alive"])


func test_simulate_folded_orientation() -> void:
	var cells := U.cells(["....", "X..."])
	assert_false(P.simulate(cells, 2, 0, false)["alive"])
	assert_true(P.simulate(cells, 2, 0, true)["alive"])
