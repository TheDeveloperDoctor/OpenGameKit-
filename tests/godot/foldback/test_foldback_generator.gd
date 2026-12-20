extends OGKTestCase

const U := preload("res://tests/godot/foldback/foldback_test_utils.gd")
const P := preload("res://examples/foldback/scripts/sim/foldback_panel.gd")
const SAMPLES_PER_LEVEL := 300


func _generator(seed_value: int) -> FoldbackPanelGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return FoldbackPanelGenerator.new(rng, U.tuning())


func test_every_generated_panel_is_fair() -> void:
	var gen := _generator(1234)
	var unfair := 0
	for level: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
		for i in SAMPLES_PER_LEVEL:
			var panel := gen.generate(0, level)
			if not FoldbackPanelGenerator.is_fair(panel.cells, panel.rows):
				unfair += 1
	assert_eq(unfair, 0, "unfair panels generated")


func test_panels_above_threshold_contain_a_decision() -> void:
	var gen := _generator(99)
	var tuning := U.tuning()
	var with_decision := 0
	for i in SAMPLES_PER_LEVEL:
		var panel := gen.generate(0, 0.6)
		if FoldbackPanelGenerator.has_decision(panel.cells, panel.rows):
			with_decision += 1
	# Fallback panels (no decision) are allowed but must be rare.
	assert_true(
		with_decision >= SAMPLES_PER_LEVEL * 0.95,
		"only %d/%d panels had a decision" % [with_decision, SAMPLES_PER_LEVEL]
	)
	assert_true(tuning.decision_min_level < 0.6)


func test_generation_is_deterministic_per_seed() -> void:
	var a := _generator(7)
	var b := _generator(7)
	for i in 20:
		assert_eq(a.generate(i * 5, 0.5).cells, b.generate(i * 5, 0.5).cells)


func test_first_row_is_always_empty() -> void:
	var gen := _generator(5)
	for i in 100:
		var panel := gen.generate(0, 1.0)
		for lane in P.LANES:
			assert_eq(panel.cell_at(0, lane), P.EMPTY)


func test_difficulty_shrinks_panels_and_adds_hazards() -> void:
	var gen := _generator(3)
	var easy_hazards := 0
	var hard_hazards := 0
	for i in 200:
		var easy := gen.generate(0, 0.0)
		var hard := gen.generate(0, 1.0)
		assert_eq(easy.rows, U.tuning().rows_easy)
		assert_eq(hard.rows, U.tuning().rows_hard)
		easy_hazards += easy.cells.count(P.HAZARD)
		hard_hazards += hard.cells.count(P.HAZARD)
	var easy_density := float(easy_hazards) / (200 * U.tuning().rows_easy)
	var hard_density := float(hard_hazards) / (200 * U.tuning().rows_hard)
	assert_true(hard_density > easy_density, "hazard density should rise (%.2f -> %.2f)" % [easy_density, hard_density])


func test_fairness_check_rejects_impossible_panel() -> void:
	var walls := U.cells(["....", "XXXX"])
	assert_false(FoldbackPanelGenerator.is_fair(walls, 2))
	var mirrored_pair := U.cells(["....", ".XX."])
	assert_false(FoldbackPanelGenerator.is_fair(mirrored_pair, 2), "lane 1 and its mirror lane 2 are both blocked")
	assert_true(FoldbackPanelGenerator.is_fair(U.cells(["....", ".X.."]), 2))
