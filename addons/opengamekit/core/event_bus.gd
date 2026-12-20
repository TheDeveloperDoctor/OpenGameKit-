class_name OGKEventBus
extends RefCounted
## Publish/subscribe hub keyed by event name.
##
## Use it to decouple systems that should not hold references to each other,
## e.g. gameplay emitting [code]&"player.died"[/code] while audio, UI and
## achievements react independently. Listeners receive one [Dictionary] payload
## so event shapes stay explicit and easy to log for AI debugging.
## [codeblock]
## var bus := OGKEventBus.new()
## bus.subscribe(&"score.changed", func(p: Dictionary) -> void: print(p.score))
## bus.emit(&"score.changed", {"score": 10})
## [/codeblock]

var _listeners: Dictionary = {}


## Registers [param listener] for [param event]. Duplicate registrations are ignored.
func subscribe(event: StringName, listener: Callable) -> void:
	var list: Array = _listeners.get(event, [])
	if list.has(listener):
		return
	list.append(listener)
	_listeners[event] = list


## Removes [param listener] from [param event]. Unknown listeners are ignored.
func unsubscribe(event: StringName, listener: Callable) -> void:
	if not _listeners.has(event):
		return
	var list: Array = _listeners[event]
	list.erase(listener)
	if list.is_empty():
		_listeners.erase(event)


## Delivers [param payload] to every listener of [param event].
## Listeners whose owner was freed are pruned automatically.
func emit(event: StringName, payload: Dictionary = {}) -> void:
	if not _listeners.has(event):
		return
	var snapshot: Array = (_listeners[event] as Array).duplicate()
	for listener: Callable in snapshot:
		if listener.is_valid():
			listener.call(payload)
		else:
			unsubscribe(event, listener)


## Number of live listeners for [param event].
func listener_count(event: StringName) -> int:
	return (_listeners.get(event, []) as Array).size()


## Removes every listener for every event.
func clear() -> void:
	_listeners.clear()
