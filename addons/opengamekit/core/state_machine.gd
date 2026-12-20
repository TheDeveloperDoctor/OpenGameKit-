class_name OGKStateMachine
extends RefCounted
## Minimal finite state machine built from callables (no node per state).
##
## States are named; each may provide [code]enter[/code], [code]update(delta)[/code]
## and [code]exit[/code] callables. When any transition is declared with [method allow],
## only declared transitions are legal, which turns accidental flow bugs into
## loud warnings instead of silent corruption.
## [codeblock]
## var fsm := OGKStateMachine.new()
## fsm.add_state(&"ready").add_state(&"playing", _on_play, _tick)
## fsm.allow(&"ready", &"playing")
## fsm.start(&"ready")
## fsm.transition_to(&"playing")
## [/codeblock]

signal state_changed(from: StringName, to: StringName)

var current: StringName = &""
var previous: StringName = &""
var time_in_state: float = 0.0

var _states: Dictionary = {}
var _transitions: Dictionary = {}


## Declares a state. Returns self for chaining.
func add_state(
	state: StringName, enter: Callable = Callable(), update: Callable = Callable(), exit: Callable = Callable()
) -> OGKStateMachine:
	_states[state] = {"enter": enter, "update": update, "exit": exit}
	return self


## Allows a transition from [param from] to [param to]. Returns self for chaining.
func allow(from: StringName, to: StringName) -> OGKStateMachine:
	var targets: Array = _transitions.get(from, [])
	if not targets.has(to):
		targets.append(to)
	_transitions[from] = targets
	return self


## Enters [param state] without checking transition rules.
func start(state: StringName) -> void:
	assert(_states.has(state), "Unknown state: %s" % state)
	current = state
	time_in_state = 0.0
	_call(state, "enter")


## Returns true when moving from the current state to [param to] is legal.
func can_transition_to(to: StringName) -> bool:
	if not _states.has(to):
		return false
	if _transitions.is_empty():
		return true
	return (_transitions.get(current, []) as Array).has(to)


## Switches to [param to], running exit/enter callables. Returns false if illegal.
func transition_to(to: StringName) -> bool:
	if not can_transition_to(to):
		push_warning("OGKStateMachine: illegal transition %s -> %s" % [current, to])
		return false
	var from := current
	_call(from, "exit")
	previous = from
	current = to
	time_in_state = 0.0
	_call(to, "enter")
	state_changed.emit(from, to)
	return true


## Advances the active state's update callable.
func update(delta: float) -> void:
	if current == &"":
		return
	time_in_state += delta
	var state: Dictionary = _states[current]
	var tick: Callable = state["update"]
	if tick.is_valid():
		tick.call(delta)


## True when the machine is currently in [param state].
func is_in(state: StringName) -> bool:
	return current == state


func _call(state: StringName, key: String) -> void:
	if not _states.has(state):
		return
	var callback: Callable = (_states[state] as Dictionary)[key]
	if callback.is_valid():
		callback.call()
