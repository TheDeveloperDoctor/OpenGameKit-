# OGKHighScoreTable

*extends RefCounted* · source: [`addons/opengamekit/scoring/high_score_table.gd`](../../addons/opengamekit/scoring/high_score_table.gd)

Local, sorted top-N score table persisted in an `OGKSaveStore`.

Each entry is ``{"score": int, "time": int (unix), "meta": Dictionary}.
Equal scores keep their original order (earlier runs rank higher).

## Methods

### `func submit(score: int, meta: Dictionary = {}) -> int`

Inserts `score`. Returns its 0-based rank, or -1 if it did not place.
O(capacity).

### `func best() -> int`

Best score, or 0 when empty.

### `func is_new_best(score: int) -> bool`

True when `score` would beat the current best.

### `func entries() -> Array[Dictionary]`

### `func clear() -> void`
