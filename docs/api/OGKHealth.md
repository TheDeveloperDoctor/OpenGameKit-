# OGKHealth

*extends RefCounted* · source: [`addons/opengamekit/gameplay/health.gd`](../../addons/opengamekit/gameplay/health.gd)

Health with an optional absorbing shield layer.

Pure logic: attach it to anything (player, enemy, destructible) and drive
presentation from its signals. Shield points absorb damage first.
```gdscript
var health := OGKHealth.new(3)
health.died.connect(_on_died)
health.damage(1)
```

## Signals

- `damaged(amount: int, remaining: int, absorbed_by_shield: bool)`
- `healed(amount: int, remaining: int)`
- `shield_changed(shield: int)`
- `died`

## Methods

### `func damage(amount: int = 1) -> void`

Applies `amount` damage. Shield absorbs one point per point of damage.

### `func heal(amount: int = 1) -> void`

Restores up to `amount` health (never above `max_health`).

### `func add_shield(amount: int = 1) -> bool`

Adds shield points up to `max_shield`. Returns true if any were added.

### `func reset() -> void`

Full health, no shield.

### `func is_dead() -> bool`
