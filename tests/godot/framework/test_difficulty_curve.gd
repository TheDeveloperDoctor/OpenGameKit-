extends OGKTestCase


func test_linear_ramp() -> void:
	var curve := OGKDifficultyCurve.new()
	curve.ramp_seconds = 10.0
	assert_near(curve.level_at(0.0), 0.0)
	assert_near(curve.level_at(5.0), 0.5)
	assert_near(curve.level_at(10.0), 1.0)


func test_clamps_outside_range() -> void:
	var curve := OGKDifficultyCurve.new()
	curve.ramp_seconds = 10.0
	assert_near(curve.level_at(-3.0), 0.0)
	assert_near(curve.level_at(99.0), 1.0)


func test_exponent_backloads_difficulty() -> void:
	var curve := OGKDifficultyCurve.new()
	curve.ramp_seconds = 10.0
	curve.exponent = 2.0
	assert_near(curve.level_at(5.0), 0.25)


func test_start_level_offsets_curve() -> void:
	var curve := OGKDifficultyCurve.new()
	curve.ramp_seconds = 10.0
	curve.start_level = 0.2
	assert_near(curve.level_at(0.0), 0.2)
	assert_near(curve.level_at(10.0), 1.0)


func test_zero_ramp_is_max_difficulty() -> void:
	var curve := OGKDifficultyCurve.new()
	curve.ramp_seconds = 0.0
	assert_near(curve.level_at(0.0), 1.0)


func test_lerp_at_interpolates() -> void:
	var curve := OGKDifficultyCurve.new()
	curve.ramp_seconds = 4.0
	assert_near(curve.lerp_at(2.0, 10.0, 20.0), 15.0)
