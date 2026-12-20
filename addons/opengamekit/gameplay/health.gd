class_name OGKHealth
extends RefCounted
## Health with an optional absorbing shield layer.
##
## Pure logic: attach it to anything (player, enemy, destructible) and drive
## presentation from its signals. Shield points absorb damage first.
## [codeblock]
## var health := OGKHealth.new(3)
## health.died.connect(_on_died)
## health.damage(1)
## [/codeblock]

signal damaged(amount: int, remaining: int, absorbed_by_shield: bool)
signal healed(amount: int, remaining: int)
signal shield_changed(shield: int)
signal died

var max_health: int
var current: int
var shield: int = 0
var max_shield: int


func _init(health: int = 1, shield_capacity: int = 1) -> void:
	assert(health > 0, "OGKHealth needs at least 1 max health")
	max_health = health
	current = health
	max_shield = maxi(shield_capacity, 0)


## Applies [param amount] damage. Shield absorbs one point per point of damage.
func damage(amount: int = 1) -> void:
	if amount <= 0 or is_dead():
		return
	var absorbed := mini(shield, amount)
	if absorbed > 0:
		shield -= absorbed
		shield_changed.emit(shield)
	var remaining_damage := amount - absorbed
	current = maxi(current - remaining_damage, 0)
	damaged.emit(amount, current, remaining_damage == 0)
	if current == 0:
		died.emit()


## Restores up to [param amount] health (never above [member max_health]).
func heal(amount: int = 1) -> void:
	if amount <= 0 or is_dead():
		return
	var before := current
	current = mini(current + amount, max_health)
	if current != before:
		healed.emit(current - before, current)


## Adds shield points up to [member max_shield]. Returns true if any were added.
func add_shield(amount: int = 1) -> bool:
	var before := shield
	shield = clampi(shield + amount, 0, max_shield)
	if shield == before:
		return false
	shield_changed.emit(shield)
	return true


## Full health, no shield.
func reset() -> void:
	current = max_health
	shield = 0
	shield_changed.emit(shield)


func is_dead() -> bool:
	return current <= 0
