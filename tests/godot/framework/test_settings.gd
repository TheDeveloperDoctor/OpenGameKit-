extends OGKTestCase


func test_register_returns_default() -> void:
	var settings := OGKSettings.new()
	settings.register(&"volume", 0.8)
	assert_near(settings.get_value(&"volume"), 0.8)


func test_set_value_emits_and_coerces_int_to_float() -> void:
	var settings := OGKSettings.new()
	settings.register(&"volume", 1.0)
	var changes := watch(settings.changed)
	assert_true(settings.set_value(&"volume", 0))
	assert_eq(typeof(settings.get_value(&"volume")), TYPE_FLOAT)
	assert_eq(changes.size(), 1)


func test_wrong_type_is_rejected() -> void:
	var settings := OGKSettings.new()
	settings.register(&"haptics", true)
	assert_false(settings.set_value(&"haptics", "yes"))
	assert_eq(settings.get_value(&"haptics"), true)


func test_unknown_key_is_rejected() -> void:
	var settings := OGKSettings.new()
	assert_false(settings.set_value(&"nope", 1))


func test_same_value_does_not_emit() -> void:
	var settings := OGKSettings.new()
	settings.register(&"haptics", true)
	var changes := watch(settings.changed)
	settings.set_value(&"haptics", true)
	assert_eq(changes.size(), 0)


func test_values_persist_through_store() -> void:
	var store := OGKSaveStore.new("user://unused.json")
	var settings := OGKSettings.new(store)
	settings.register(&"volume", 1.0)
	settings.set_value(&"volume", 0.25)
	var restored := OGKSettings.new(store)
	restored.register(&"volume", 1.0)
	assert_near(restored.get_value(&"volume"), 0.25)


func test_stored_value_of_wrong_type_falls_back_to_default() -> void:
	var store := OGKSaveStore.new("user://unused.json")
	store.set_value(OGKSettings.STORE_KEY, {"haptics": "garbage"})
	var settings := OGKSettings.new(store)
	settings.register(&"haptics", true)
	assert_eq(settings.get_value(&"haptics"), true)


func test_definitions_keep_registration_order_and_meta() -> void:
	var settings := OGKSettings.new()
	settings.register(&"b", 1.0, {"label": "B"})
	settings.register(&"a", false)
	var defs := settings.definitions()
	assert_eq(defs[0]["key"], &"b")
	assert_eq(defs[0]["meta"]["label"], "B")
	assert_eq(defs[1]["key"], &"a")


func test_reset_to_defaults() -> void:
	var settings := OGKSettings.new()
	settings.register(&"v", 1.0)
	settings.set_value(&"v", 0.1)
	settings.reset_to_defaults()
	assert_near(settings.get_value(&"v"), 1.0)
