extends OGKTestCase


func test_exact_match_wins() -> void:
	assert_eq(OGKLocale.best_match("pt_BR", PackedStringArray(["en", "pt_BR"])), "pt_BR")


func test_language_fallback() -> void:
	assert_eq(OGKLocale.best_match("es_MX", PackedStringArray(["en", "es"])), "es")
	assert_eq(OGKLocale.best_match("pt", PackedStringArray(["en", "pt_BR"])), "pt_BR")


func test_unknown_falls_back_to_english() -> void:
	assert_eq(OGKLocale.best_match("ja_JP", PackedStringArray(["en", "es"])), "en")


func test_project_translations_are_loaded() -> void:
	assert_has(OGKLocale.available(), "en")
