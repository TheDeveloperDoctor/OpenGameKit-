class_name OGKAchievements
extends RefCounted
## Local achievements with counters, persisted in an [OGKSaveStore].
##
## Define achievements once at boot, then report progress from gameplay events.
## Counter achievements unlock when progress reaches [code]target[/code];
## [method report_max] suits "best in a single run" goals.
## [codeblock]
## achievements.define(&"gem_hoarder", "ACH_GEMS", "ACH_GEMS_DESC", 50)
## achievements.add_progress(&"gem_hoarder", 3)
## [/codeblock]

signal unlocked(id: StringName, definition: Dictionary)

const STORE_KEY := "achievements"

var _store: OGKSaveStore
var _order: Array[StringName] = []
var _defs: Dictionary = {}
var _progress: Dictionary = {}
var _unlocked: Dictionary = {}


func _init(store: OGKSaveStore = null) -> void:
	_store = store
	if _store == null:
		return
	var saved := _store.get_dict(STORE_KEY)
	var progress: Dictionary = saved.get("progress", {})
	var done: Dictionary = saved.get("unlocked", {})
	for key: String in progress:
		_progress[StringName(key)] = int(progress[key])
	for key: String in done:
		_unlocked[StringName(key)] = int(done[key])


## Declares an achievement. [param title] and [param description] are translation keys.
func define(id: StringName, title: String, description: String, target: int = 1, hidden: bool = false) -> void:
	assert(target > 0, "Achievement target must be positive")
	if not _defs.has(id):
		_order.append(id)
	_defs[id] = {"id": id, "title": title, "description": description, "target": target, "hidden": hidden}


## Adds [param amount] to a counter achievement.
func add_progress(id: StringName, amount: int = 1) -> void:
	if amount > 0:
		_set_progress(id, progress_of(id) + amount)


## Raises progress to [param value] if higher (for best-of-run goals).
func report_max(id: StringName, value: int) -> void:
	if value > progress_of(id):
		_set_progress(id, value)


func unlock(id: StringName) -> void:
	assert(_defs.has(id), "Unknown achievement: %s" % id)
	_set_progress(id, int(_defs[id]["target"]))


func is_unlocked(id: StringName) -> bool:
	return _unlocked.has(id)


func progress_of(id: StringName) -> int:
	return int(_progress.get(id, 0))


func unlocked_count() -> int:
	var total := 0
	for id in _order:
		if _unlocked.has(id):
			total += 1
	return total


func defined_count() -> int:
	return _order.size()


## Ordered definitions merged with progress/unlock state, for UI lists.
func all() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for id in _order:
		var entry: Dictionary = (_defs[id] as Dictionary).duplicate()
		entry["progress"] = mini(progress_of(id), int(entry["target"]))
		entry["unlocked"] = _unlocked.has(id)
		list.append(entry)
	return list


func _set_progress(id: StringName, value: int) -> void:
	if not _defs.has(id):
		push_warning("OGKAchievements: unknown id %s" % id)
		return
	if _unlocked.has(id):
		return
	_progress[id] = value
	if value >= int(_defs[id]["target"]):
		_unlocked[id] = int(Time.get_unix_time_from_system())
		unlocked.emit(id, _defs[id])
	_write_store()


func _write_store() -> void:
	if _store == null:
		return
	var progress := {}
	var done := {}
	for id: StringName in _progress:
		progress[String(id)] = _progress[id]
	for id: StringName in _unlocked:
		done[String(id)] = _unlocked[id]
	_store.set_value(STORE_KEY, {"progress": progress, "unlocked": done})
