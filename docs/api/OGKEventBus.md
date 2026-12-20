# OGKEventBus

*extends RefCounted* · source: [`addons/opengamekit/core/event_bus.gd`](../../addons/opengamekit/core/event_bus.gd)

Publish/subscribe hub keyed by event name.

Use it to decouple systems that should not hold references to each other,
e.g. gameplay emitting ``&"player.died" while audio, UI and
achievements react independently. Listeners receive one `Dictionary` payload
so event shapes stay explicit and easy to log for AI debugging.
```gdscript
var bus := OGKEventBus.new()
bus.subscribe(&"score.changed", func(p: Dictionary) -> void: print(p.score))
bus.emit(&"score.changed", {"score": 10})
```

## Methods

### `func subscribe(event: StringName, listener: Callable) -> void`

Registers `listener` for `event`. Duplicate registrations are ignored.

### `func unsubscribe(event: StringName, listener: Callable) -> void`

Removes `listener` from `event`. Unknown listeners are ignored.

### `func emit(event: StringName, payload: Dictionary = {}) -> void`

Delivers `payload` to every listener of `event`.
Listeners whose owner was freed are pruned automatically.

### `func listener_count(event: StringName) -> int`

Number of live listeners for `event`.

### `func clear() -> void`

Removes every listener for every event.
