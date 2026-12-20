# OGKAchievements

*extends RefCounted* · source: [`addons/opengamekit/progression/achievements.gd`](../../addons/opengamekit/progression/achievements.gd)

Local achievements with counters, persisted in an `OGKSaveStore`.

Define achievements once at boot, then report progress from gameplay events.
Counter achievements unlock when progress reaches ``target;
`report_max` suits "best in a single run" goals.
```gdscript
achievements.define(&"gem_hoarder", "ACH_GEMS", "ACH_GEMS_DESC", 50)
achievements.add_progress(&"gem_hoarder", 3)
```

## Signals

- `unlocked(id: StringName, definition: Dictionary)`

## Methods

### `func define(id: StringName, title: String, description: String, target: int = 1, hidden: bool = false) -> void`

Declares an achievement. `title` and `description` are translation keys.

### `func add_progress(id: StringName, amount: int = 1) -> void`

Adds `amount` to a counter achievement.

### `func report_max(id: StringName, value: int) -> void`

Raises progress to `value` if higher (for best-of-run goals).

### `func unlock(id: StringName) -> void`

### `func is_unlocked(id: StringName) -> bool`

### `func progress_of(id: StringName) -> int`

### `func unlocked_count() -> int`

### `func defined_count() -> int`

### `func all() -> Array[Dictionary]`

Ordered definitions merged with progress/unlock state, for UI lists.
