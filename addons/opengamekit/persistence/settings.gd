class_name OGKSettings
extends RefCounted
## Typed, persisted player settings with UI metadata.
##
## Register each setting once with a default value; the default's type is
## enforced on every write. Metadata drives [OGKSettingsPanel] so new settings
## appear in the UI without extra code.
## [codeblock]
## settings.register(&"sfx_volume", 1.0, {"label": "SETTINGS_SFX", "min": 0.0, "max": 1.0})
## settings.register(&"haptics", true, {"label": "SETTINGS_HAPTICS"})
## settings.set_value(&"sfx_volume", 0.5)
## [/codeblock]
## Metadata keys: [code]label[/code] (translation key), [code]min[/code]/[code]max[/code]/
## [code]step[/code] for numbers, [code]choices[/code] (Array of String) for choice
## settings, [code]hidden[/code] to keep it out of generated UI.

signal changed(key: StringName, value: Variant)

const STORE_KEY := "settings"

var _store: OGKSaveStore
var _order: Array[StringName] = []
var _defaults: Dictionary = {}
var _meta: Dictionary = {}
var _values: Dictionary = {}


## [param store] may be null for tests or session-only settings.
func _init(store: OGKSaveStore = null) -> void:
	_store = store


## Declares a setting. Re-registering keeps the stored value but updates metadata.
func register(key: StringName, default_value: Variant, meta: Dictionary = {}) -> void:
	if not _defaults.has(key):
		_order.append(key)
	_defaults[key] = default_value
	_meta[key] = meta
	var stored: Dictionary = _store.get_dict(STORE_KEY) if _store else {}
	var coerced: Variant = _coerce(stored.get(String(key)), default_value)
	_values[key] = coerced if coerced != null else default_value


func has(key: StringName) -> bool:
	return _defaults.has(key)


func get_value(key: StringName) -> Variant:
	assert(_defaults.has(key), "Unknown setting: %s" % key)
	return _values.get(key)


## Sets [param key]; returns false (and warns) when the type does not match the default.
func set_value(key: StringName, value: Variant) -> bool:
	if not _defaults.has(key):
		push_warning("OGKSettings: unknown setting %s" % key)
		return false
	var coerced: Variant = _coerce(value, _defaults[key])
	if coerced == null:
		push_warning("OGKSettings: wrong type for %s: %s" % [key, type_string(typeof(value))])
		return false
	if _values[key] == coerced:
		return true
	_values[key] = coerced
	_write_store()
	changed.emit(key, coerced)
	return true


## Ordered settings with metadata, for generated UIs.
func definitions() -> Array[Dictionary]:
	var defs: Array[Dictionary] = []
	for key in _order:
		defs.append({"key": key, "default": _defaults[key], "value": _values[key], "meta": _meta[key]})
	return defs


func reset_to_defaults() -> void:
	for key in _order:
		set_value(key, _defaults[key])


func _write_store() -> void:
	if _store == null:
		return
	var out := {}
	for key in _order:
		out[String(key)] = _values[key]
	_store.set_value(STORE_KEY, out)


## Converts [param value] to the default's type; null when incompatible.
static func _coerce(value: Variant, default_value: Variant) -> Variant:
	if value == null:
		return null
	match typeof(default_value):
		TYPE_FLOAT:
			return float(value) if (value is float or value is int) else null
		TYPE_INT:
			return int(value) if (value is float or value is int) else null
		TYPE_BOOL:
			return value if value is bool else null
		TYPE_STRING, TYPE_STRING_NAME:
			return String(value) if (value is String or value is StringName) else null
	return value if typeof(value) == typeof(default_value) else null
