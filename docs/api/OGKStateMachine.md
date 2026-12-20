# OGKStateMachine

*extends RefCounted* · source: [`addons/opengamekit/core/state_machine.gd`](../../addons/opengamekit/core/state_machine.gd)

Minimal finite state machine built from callables (no node per state).

States are named; each may provide ``enter, ``update(delta)
and ``exit callables. When any transition is declared with `allow`,
only declared transitions are legal, which turns accidental flow bugs into
loud warnings instead of silent corruption.
```gdscript
var fsm := OGKStateMachine.new()
fsm.add_state(&"ready").add_state(&"playing", _on_play, _tick)
fsm.allow(&"ready", &"playing")
fsm.start(&"ready")
fsm.transition_to(&"playing")
```

## Signals

- `state_changed(from: StringName, to: StringName)`

## Methods

### `func add_state(state: StringName, enter: Callable = Callable(), update: Callable = Callable(), exit: Callable = Callable()) -> OGKStateMachine`

Declares a state. Returns self for chaining.

### `func allow(from: StringName, to: StringName) -> OGKStateMachine`

Allows a transition from `from` to `to`. Returns self for chaining.

### `func start(state: StringName) -> void`

Enters `state` without checking transition rules.

### `func can_transition_to(to: StringName) -> bool`

Returns true when moving from the current state to `to` is legal.

### `func transition_to(to: StringName) -> bool`

Switches to `to`, running exit/enter callables. Returns false if illegal.

### `func update(delta: float) -> void`

Advances the active state's update callable.

### `func is_in(state: StringName) -> bool`

True when the machine is currently in `state`.
