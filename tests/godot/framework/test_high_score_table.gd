extends OGKTestCase


func test_submit_sorts_descending_and_returns_rank() -> void:
	var table := OGKHighScoreTable.new(null, "hs", 3)
	assert_eq(table.submit(10), 0)
	assert_eq(table.submit(30), 0)
	assert_eq(table.submit(20), 1)
	var scores: Array = table.entries().map(func(e: Dictionary) -> int: return e["score"])
	assert_eq(scores, [30, 20, 10])


func test_scores_below_capacity_do_not_place() -> void:
	var table := OGKHighScoreTable.new(null, "hs", 2)
	table.submit(50)
	table.submit(40)
	assert_eq(table.submit(10), -1)
	assert_eq(table.entries().size(), 2)


func test_equal_score_ranks_after_existing() -> void:
	var table := OGKHighScoreTable.new(null, "hs", 5)
	table.submit(10, {"run": 1})
	assert_eq(table.submit(10, {"run": 2}), 1)


func test_best_and_new_best() -> void:
	var table := OGKHighScoreTable.new()
	assert_eq(table.best(), 0)
	table.submit(12)
	assert_eq(table.best(), 12)
	assert_true(table.is_new_best(13))
	assert_false(table.is_new_best(12))


func test_persists_through_store_with_int_scores() -> void:
	var store := OGKSaveStore.new("user://unused.json")
	var table := OGKHighScoreTable.new(store, "hs", 5)
	table.submit(7)
	store.set_value("hs", [{"score": 9.0, "time": 0, "meta": {}}, {"score": 7.0, "time": 0, "meta": {}}])
	var restored := OGKHighScoreTable.new(store, "hs", 5)
	assert_eq(restored.best(), 9)
	assert_eq(typeof(restored.entries()[0]["score"]), TYPE_INT)


func test_clear_empties_table() -> void:
	var table := OGKHighScoreTable.new()
	table.submit(1)
	table.clear()
	assert_eq(table.entries().size(), 0)
