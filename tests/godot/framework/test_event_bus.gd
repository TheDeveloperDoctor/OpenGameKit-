extends OGKTestCase

var _received: Array[Dictionary] = []


func before_each() -> void:
	_received.clear()


func _record(payload: Dictionary) -> void:
	_received.append(payload)


func test_emit_delivers_payload_to_subscriber() -> void:
	var bus := OGKEventBus.new()
	bus.subscribe(&"score", _record)
	bus.emit(&"score", {"value": 3})
	assert_eq(_received.size(), 1)
	assert_eq(_received[0]["value"], 3)


func test_duplicate_subscription_is_ignored() -> void:
	var bus := OGKEventBus.new()
	bus.subscribe(&"score", _record)
	bus.subscribe(&"score", _record)
	assert_eq(bus.listener_count(&"score"), 1)


func test_unsubscribe_stops_delivery() -> void:
	var bus := OGKEventBus.new()
	bus.subscribe(&"score", _record)
	bus.unsubscribe(&"score", _record)
	bus.emit(&"score", {})
	assert_eq(_received.size(), 0)
	assert_eq(bus.listener_count(&"score"), 0)


func test_emit_without_listeners_is_safe() -> void:
	var bus := OGKEventBus.new()
	bus.emit(&"nothing")
	assert_eq(bus.listener_count(&"nothing"), 0)


func test_freed_listener_is_pruned() -> void:
	var bus := OGKEventBus.new()
	var owner := Node.new()
	bus.subscribe(&"ping", owner.queue_free)
	owner.free()
	bus.emit(&"ping", {})
	assert_eq(bus.listener_count(&"ping"), 0)


func test_listener_can_unsubscribe_during_emit() -> void:
	var bus := OGKEventBus.new()
	var calls := [0]
	var once := func(_p: Dictionary) -> void: calls[0] += 1
	bus.subscribe(&"tick", once)
	bus.subscribe(&"tick", func(_p: Dictionary) -> void: bus.unsubscribe(&"tick", once))
	bus.emit(&"tick")
	bus.emit(&"tick")
	assert_eq(calls[0], 1)
	bus.clear()  # the second listener captures `bus`; break the reference cycle
