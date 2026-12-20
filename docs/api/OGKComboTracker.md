# OGKComboTracker

*extends RefCounted* · source: [`addons/opengamekit/scoring/combo_tracker.gd`](../../addons/opengamekit/scoring/combo_tracker.gd)

Combo counter with a stepped score multiplier and optional idle timeout.

Every `hits_per_step` hits raise the multiplier by one, capped at
`max_multiplier`. With `timeout` > 0, the combo breaks when no
hit arrives in time; call `update` each frame only while playing.

## Signals

- `combo_changed(count: int, multiplier: int)`
- `combo_broken(final_count: int)`

## Methods

### `func hit(amount: int = 1) -> void`

Registers `amount` hits and refreshes the timeout.

### `func break_combo() -> void`

Ends the current combo (no-op when already at zero).

### `func update(delta: float) -> void`

Advances the idle timer; breaks the combo on timeout.

### `func multiplier() -> int`

Current score multiplier (>= 1).

### `func time_left_ratio() -> float`

Fraction of the timeout remaining, 1.0 when no timeout applies. Handy for UI bars.

### `func reset() -> void`

Clears count and best (start of a new run).
