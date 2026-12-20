class_name OGKSaveStore
extends RefCounted
## Versioned JSON key/value persistence with atomic writes.
##
## Systems (settings, high scores, achievements) write into the in-memory store;
## call [method save_data] at safe points (run end, app pause) to flush to disk.
## JSON is used instead of [method @GlobalScope.str_to_var] because save files are
## user-editable and must never be able to construct objects.
## [br][br]
## JSON has no integer type, so read numbers with [method get_int] / [method get_float].

const VERSION_KEY := "_ogk_version"
const TEMP_SUFFIX := ".tmp"
const CORRUPT_SUFFIX := ".corrupt"

var path: String
var version: int

var _data: Dictionary = {}
var _migrations: Dictionary = {}


func _init(file_path: String, data_version: int = 1) -> void:
	assert(not file_path.is_empty(), "OGKSaveStore needs a path")
	assert(data_version >= 1, "Save version starts at 1")
	path = file_path
	version = data_version


## Registers [param migrate] ([code]func(data: Dictionary) -> Dictionary[/code]) that
## upgrades data saved at [param from_version] to [code]from_version + 1[/code].
func add_migration(from_version: int, migrate: Callable) -> void:
	_migrations[from_version] = migrate


## Loads from disk. A missing file is not an error (fresh install → empty data).
## A corrupt file is moved aside to [code]<path>.corrupt[/code] and
## [constant ERR_FILE_CORRUPT] is returned so callers can inform the player.
func load_data() -> Error:
	_data = {}
	if not FileAccess.file_exists(path):
		return OK
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty() and FileAccess.get_open_error() != OK:
		return FileAccess.get_open_error()
	var json := JSON.new()
	var parse_error := json.parse(text)
	var parsed: Variant = json.data if parse_error == OK else null
	if not parsed is Dictionary:
		push_warning("OGKSaveStore: corrupt save at %s, moved aside" % path)
		DirAccess.rename_absolute(path, path + CORRUPT_SUFFIX)
		return ERR_FILE_CORRUPT
	_data = _migrate(parsed as Dictionary)
	return OK


## Writes to a temp file then renames it over the target, so a crash mid-write
## never leaves a truncated save behind.
func save_data() -> Error:
	var out := _data.duplicate(true)
	out[VERSION_KEY] = version
	var temp_path := path + TEMP_SUFFIX
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(out, "\t"))
	file.close()
	return DirAccess.rename_absolute(temp_path, path)


func get_value(key: String, default_value: Variant = null) -> Variant:
	return _data.get(key, default_value)


func get_int(key: String, default_value: int = 0) -> int:
	var value: Variant = _data.get(key, default_value)
	return int(value) if (value is int or value is float) else default_value


func get_float(key: String, default_value: float = 0.0) -> float:
	var value: Variant = _data.get(key, default_value)
	return float(value) if (value is int or value is float) else default_value


func get_dict(key: String) -> Dictionary:
	var value: Variant = _data.get(key, {})
	return (value as Dictionary).duplicate(true) if value is Dictionary else {}


func set_value(key: String, value: Variant) -> void:
	assert(key != VERSION_KEY, "%s is reserved" % VERSION_KEY)
	_data[key] = value


func has_value(key: String) -> bool:
	return _data.has(key)


func erase(key: String) -> void:
	_data.erase(key)


## Deep copy of all stored data.
func data() -> Dictionary:
	return _data.duplicate(true)


## Removes all data in memory (does not touch disk until [method save_data]).
func clear() -> void:
	_data.clear()


func _migrate(loaded: Dictionary) -> Dictionary:
	var from := int(loaded.get(VERSION_KEY, version))
	loaded.erase(VERSION_KEY)
	while from < version:
		var migrate: Callable = _migrations.get(from, Callable())
		if migrate.is_valid():
			loaded = migrate.call(loaded)
		from += 1
	return loaded
