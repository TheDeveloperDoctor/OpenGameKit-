extends OGKTestCase


func test_multiplier_steps_every_n_hits() -> void:
	var combo := OGKComboTracker.new(5, 8)
	assert_eq(combo.multiplier(), 1)
	combo.hit(4)
	assert_eq(combo.multiplier(), 1)
	combo.hit(1)
	assert_eq(combo.multiplier(), 2)


func test_multiplier_is_capped() -> void:
	var combo := OGKComboTracker.new(1, 3)
	combo.hit(10)
	assert_eq(combo.multiplier(), 3)


func test_break_resets_count_keeps_best() -> void:
	var combo := OGKComboTracker.new(5)
	var breaks := watch(combo.combo_broken)
	combo.hit(7)
	combo.break_combo()
	assert_eq(combo.count, 0)
	assert_eq(combo.best, 7)
	assert_eq(breaks, [[7]])


func test_break_at_zero_does_not_signal() -> void:
	var combo := OGKComboTracker.new()
	var breaks := watch(combo.combo_broken)
	combo.break_combo()
	assert_eq(breaks.size(), 0)


func test_timeout_breaks_combo() -> void:
	var combo := OGKComboTracker.new(5, 8, 1.0)
	combo.hit()
	combo.update(0.6)
	assert_eq(combo.count, 1)
	assert_near(combo.time_left_ratio(), 0.4, 0.001)
	combo.update(0.5)
	assert_eq(combo.count, 0)


func test_hit_refreshes_timeout() -> void:
	var combo := OGKComboTracker.new(5, 8, 1.0)
	combo.hit()
	combo.update(0.9)
	combo.hit()
	combo.update(0.9)
	assert_eq(combo.count, 2)


func test_non_positive_hits_ignored() -> void:
	var combo := OGKComboTracker.new()
	combo.hit(0)
	combo.hit(-3)
	assert_eq(combo.count, 0)
