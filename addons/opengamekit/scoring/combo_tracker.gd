class_name OGKComboTracker
extends RefCounted
## Combo counter with a stepped score multiplier and optional idle timeout.
##
## Every [member hits_per_step] hits raise the multiplier by one, capped at
## [member max_multiplier]. With [member timeout] > 0, the combo breaks when no
## hit arrives in time; call [method update] each frame only while playing.

signal combo_changed(count: int, multiplier: int)
signal combo_broken(final_count: int)

var count: int = 0
var best: int = 0
var hits_per_step: int
var max_multiplier: int
## Seconds without a hit before the combo breaks. 0 disables the timeout.
var timeout: float
var idle_time: float = 0.0


func _init(step: int = 5, multiplier_cap: int = 8, idle_timeout: float = 0.0) -> void:
	assert(step > 0, "hits_per_step must be positive")
	hits_per_step = step
	max_multiplier = maxi(multiplier_cap, 1)
	timeout = maxf(idle_timeout, 0.0)


## Registers [param amount] hits and refreshes the timeout.
func hit(amount: int = 1) -> void:
	if amount <= 0:
		return
	count += amount
	best = maxi(best, count)
	idle_time = 0.0
	combo_changed.emit(count, multiplier())


## Ends the current combo (no-op when already at zero).
func break_combo() -> void:
	if count == 0:
		return
	var final_count := count
	count = 0
	idle_time = 0.0
	combo_broken.emit(final_count)
	combo_changed.emit(0, 1)


## Advances the idle timer; breaks the combo on timeout.
func update(delta: float) -> void:
	if timeout <= 0.0 or count == 0:
		return
	idle_time += delta
	if idle_time >= timeout:
		break_combo()


## Current score multiplier (>= 1).
func multiplier() -> int:
	return mini(1 + floori(float(count) / hits_per_step), max_multiplier)


## Fraction of the timeout remaining, 1.0 when no timeout applies. Handy for UI bars.
func time_left_ratio() -> float:
	if timeout <= 0.0 or count == 0:
		return 1.0
	return clampf(1.0 - idle_time / timeout, 0.0, 1.0)


## Clears count and best (start of a new run).
func reset() -> void:
	count = 0
	best = 0
	idle_time = 0.0
