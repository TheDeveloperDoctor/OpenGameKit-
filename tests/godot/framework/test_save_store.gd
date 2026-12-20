extends OGKTestCase

const PATH := "user://ogk_unit_save_store.json"


func after_each() -> void:
	for suffix in ["", ".tmp", ".corrupt"]:
		if FileAccess.file_exists(PATH + suffix):
			DirAccess.remove_absolute(PATH + suffix)


func test_missing_file_loads_empty() -> void:
	var store := OGKSaveStore.new(PATH)
	assert_eq(store.load_data(), OK)
	assert_eq(store.data(), {})


func test_round_trip_preserves_values() -> void:
	var store := OGKSaveStore.new(PATH)
	store.set_value("best", 42)
	store.set_value("name", "fold")
	store.set_value("opts", {"a": true})
	assert_eq(store.save_data(), OK)
	var reloaded := OGKSaveStore.new(PATH)
	assert_eq(reloaded.load_data(), OK)
	assert_eq(reloaded.get_int("best"), 42)
	assert_eq(reloaded.get_value("name"), "fold")
	assert_eq(reloaded.get_dict("opts"), {"a": true})
	assert_false(FileAccess.file_exists(PATH + ".tmp"), "temp file must be renamed away")


func test_typed_getters_fall_back_on_wrong_type() -> void:
	var store := OGKSaveStore.new(PATH)
	store.set_value("best", "not a number")
	assert_eq(store.get_int("best", 7), 7)
	assert_near(store.get_float("missing", 1.5), 1.5)
	assert_eq(store.get_dict("best"), {})


func test_corrupt_file_is_moved_aside() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("{not json")
	file.close()
	var store := OGKSaveStore.new(PATH)
	assert_eq(store.load_data(), ERR_FILE_CORRUPT)
	assert_true(FileAccess.file_exists(PATH + ".corrupt"))
	assert_eq(store.data(), {})


func test_migrations_upgrade_old_versions() -> void:
	var old := OGKSaveStore.new(PATH, 1)
	old.set_value("score", 10)
	old.save_data()
	var store := OGKSaveStore.new(PATH, 3)
	store.add_migration(
		1,
		func(d: Dictionary) -> Dictionary:
			d["best"] = d["score"]
			d.erase("score")
			return d
	)
	store.add_migration(
		2,
		func(d: Dictionary) -> Dictionary:
			d["best"] = int(d["best"]) * 2
			return d
	)
	assert_eq(store.load_data(), OK)
	assert_eq(store.get_int("best"), 20)
	assert_false(store.has_value("score"))


func test_version_key_is_not_exposed() -> void:
	var store := OGKSaveStore.new(PATH, 2)
	store.set_value("x", 1)
	store.save_data()
	var reloaded := OGKSaveStore.new(PATH, 2)
	reloaded.load_data()
	assert_false(reloaded.has_value(OGKSaveStore.VERSION_KEY))
