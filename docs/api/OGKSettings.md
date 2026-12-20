# OGKSettings

*extends RefCounted* · source: [`addons/opengamekit/persistence/settings.gd`](../../addons/opengamekit/persistence/settings.gd)

Typed, persisted player settings with UI metadata.

Register each setting once with a default value; the default's type is
enforced on every write. Metadata drives `OGKSettingsPanel` so new settings
appear in the UI without extra code.
```gdscript
settings.register(&"sfx_volume", 1.0, {"label": "SETTINGS_SFX", "min": 0.0, "max": 1.0})
settings.register(&"haptics", true, {"label": "SETTINGS_HAPTICS"})
settings.set_value(&"sfx_volume", 0.5)
```
Metadata keys: ``label (translation key), ``min/``max/
``step for numbers, ``choices (Array of String) for choice
settings, ``hidden to keep it out of generated UI.

## Signals

- `changed(key: StringName, value: Variant)`

## Methods

### `func register(key: StringName, default_value: Variant, meta: Dictionary = {}) -> void`

Declares a setting. Re-registering keeps the stored value but updates metadata.

### `func has(key: StringName) -> bool`

### `func get_value(key: StringName) -> Variant`

### `func set_value(key: StringName, value: Variant) -> bool`

Sets `key`; returns false (and warns) when the type does not match the default.

### `func definitions() -> Array[Dictionary]`

Ordered settings with metadata, for generated UIs.

### `func reset_to_defaults() -> void`
