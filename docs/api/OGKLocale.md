# OGKLocale

*extends RefCounted* · source: [`addons/opengamekit/core/locale.gd`](../../addons/opengamekit/core/locale.gd)

Locale selection on top of Godot's TranslationServer.

Translations come from CSV files imported by Godot and listed in
``internationalization/locale/translations. This helper resolves
the "auto" setting to the best supported locale for the device.

## Methods

### `static func available() -> PackedStringArray`

Locales that have at least one loaded translation.

### `static func best_match(preferred: String, supported: PackedStringArray) -> String`

Picks the closest match for `preferred` in `supported`:
exact ("pt_BR"), then language-only ("pt"), else `FALLBACK`.

### `static func apply(setting_value: String) -> void`

Applies a locale setting value ("auto" or a locale code).
