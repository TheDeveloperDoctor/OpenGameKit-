class_name OGKLocale
extends RefCounted
## Locale selection on top of Godot's TranslationServer.
##
## Translations come from CSV files imported by Godot and listed in
## [code]internationalization/locale/translations[/code]. This helper resolves
## the "auto" setting to the best supported locale for the device.

const AUTO := "auto"
const FALLBACK := "en"


## Locales that have at least one loaded translation.
static func available() -> PackedStringArray:
	return TranslationServer.get_loaded_locales()


## Picks the closest match for [param preferred] in [param supported]:
## exact ("pt_BR"), then language-only ("pt"), else [constant FALLBACK].
static func best_match(preferred: String, supported: PackedStringArray) -> String:
	if supported.has(preferred):
		return preferred
	var language := preferred.get_slice("_", 0)
	for locale in supported:
		if locale.get_slice("_", 0) == language:
			return locale
	return FALLBACK


## Applies a locale setting value ("auto" or a locale code).
static func apply(setting_value: String) -> void:
	var wanted := OS.get_locale() if setting_value == AUTO else setting_value
	TranslationServer.set_locale(best_match(wanted, available()))
