# OGKSaveStore

*extends RefCounted* · source: [`addons/opengamekit/persistence/save_store.gd`](../../addons/opengamekit/persistence/save_store.gd)

Versioned JSON key/value persistence with atomic writes.

Systems (settings, high scores, achievements) write into the in-memory store;
call `save_data` at safe points (run end, app pause) to flush to disk.
JSON is used instead of `@GlobalScope.str_to_var` because save files are
user-editable and must never be able to construct objects.
    
JSON has no integer type, so read numbers with `get_int` / `get_float`.

## Methods

### `func add_migration(from_version: int, migrate: Callable) -> void`

Registers `migrate` (``func(data: Dictionary) -> Dictionary) that
upgrades data saved at `from_version` to ``from_version + 1.

### `func load_data() -> Error`

Loads from disk. A missing file is not an error (fresh install → empty data).
A corrupt file is moved aside to ``<path>.corrupt and
`ERR_FILE_CORRUPT` is returned so callers can inform the player.

### `func save_data() -> Error`

Writes to a temp file then renames it over the target, so a crash mid-write
never leaves a truncated save behind.

### `func get_value(key: String, default_value: Variant = null) -> Variant`

### `func get_int(key: String, default_value: int = 0) -> int`

### `func get_float(key: String, default_value: float = 0.0) -> float`

### `func get_dict(key: String) -> Dictionary`

### `func set_value(key: String, value: Variant) -> void`

### `func has_value(key: String) -> bool`

### `func erase(key: String) -> void`

### `func data() -> Dictionary`

Deep copy of all stored data.

### `func clear() -> void`

Removes all data in memory (does not touch disk until `save_data`).
