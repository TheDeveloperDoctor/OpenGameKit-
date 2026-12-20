extends OGKTestCase


func _make(store: OGKSaveStore = null) -> OGKAchievements:
	var a := OGKAchievements.new(store)
	a.define(&"gems", "ACH_GEMS", "ACH_GEMS_DESC", 10)
	a.define(&"first", "ACH_FIRST", "ACH_FIRST_DESC")
	return a


func test_progress_unlocks_at_target_once() -> void:
	var a := _make()
	var unlocks := watch(a.unlocked)
	a.add_progress(&"gems", 6)
	assert_false(a.is_unlocked(&"gems"))
	a.add_progress(&"gems", 6)
	a.add_progress(&"gems", 6)
	assert_true(a.is_unlocked(&"gems"))
	assert_eq(unlocks.size(), 1)


func test_report_max_only_raises() -> void:
	var a := _make()
	a.report_max(&"gems", 4)
	a.report_max(&"gems", 2)
	assert_eq(a.progress_of(&"gems"), 4)


func test_unlock_directly() -> void:
	var a := _make()
	a.unlock(&"first")
	assert_eq(a.unlocked_count(), 1)
	assert_eq(a.defined_count(), 2)


func test_unknown_id_is_ignored() -> void:
	var a := _make()
	a.add_progress(&"missing", 3)
	assert_eq(a.progress_of(&"missing"), 0)


func test_all_reports_clamped_progress() -> void:
	var a := _make()
	a.add_progress(&"gems", 50)
	var list := a.all()
	assert_eq(list[0]["progress"], 10)
	assert_eq(list[0]["unlocked"], true)
	assert_eq(list[1]["unlocked"], false)


func test_state_persists_through_store() -> void:
	var store := OGKSaveStore.new("user://unused.json")
	var a := _make(store)
	a.add_progress(&"gems", 3)
	a.unlock(&"first")
	var restored := _make(store)
	assert_eq(restored.progress_of(&"gems"), 3)
	assert_true(restored.is_unlocked(&"first"))
