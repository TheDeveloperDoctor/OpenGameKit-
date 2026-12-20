class_name OGKHighScoreTable
extends RefCounted
## Local, sorted top-N score table persisted in an [OGKSaveStore].
##
## Each entry is [code]{"score": int, "time": int (unix), "meta": Dictionary}[/code].
## Equal scores keep their original order (earlier runs rank higher).

var capacity: int

var _store: OGKSaveStore
var _key: String
var _entries: Array[Dictionary] = []


func _init(store: OGKSaveStore = null, key: String = "high_scores", max_entries: int = 10) -> void:
	assert(max_entries > 0, "capacity must be positive")
	_store = store
	_key = key
	capacity = max_entries
	_load()


## Inserts [param score]. Returns its 0-based rank, or -1 if it did not place.
## O(capacity).
func submit(score: int, meta: Dictionary = {}) -> int:
	var rank := _entries.size()
	for i in _entries.size():
		if score > int(_entries[i]["score"]):
			rank = i
			break
	if rank >= capacity:
		return -1
	var entry := {"score": score, "time": int(Time.get_unix_time_from_system()), "meta": meta}
	_entries.insert(rank, entry)
	if _entries.size() > capacity:
		_entries.resize(capacity)
	_save()
	return rank


## Best score, or 0 when empty.
func best() -> int:
	return int(_entries[0]["score"]) if not _entries.is_empty() else 0


## True when [param score] would beat the current best.
func is_new_best(score: int) -> bool:
	return score > best()


func entries() -> Array[Dictionary]:
	return _entries.duplicate(true)


func clear() -> void:
	_entries.clear()
	_save()


func _load() -> void:
	if _store == null:
		return
	var raw: Variant = _store.get_value(_key, [])
	if not raw is Array:
		return
	for item: Variant in raw:
		if item is Dictionary and (item as Dictionary).has("score"):
			var entry: Dictionary = item
			entry["score"] = int(entry["score"])
			_entries.append(entry)
	_entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["score"] > b["score"])
	if _entries.size() > capacity:
		_entries.resize(capacity)


func _save() -> void:
	if _store != null:
		_store.set_value(_key, _entries.duplicate(true))
