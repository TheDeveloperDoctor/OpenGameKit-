extends OGKTestCase

var _input: OGKOneFingerInput


func before_each() -> void:
	_input = OGKOneFingerInput.new()
	add_child(_input)


func after_each() -> void:
	_input.queue_free()


func _touch(pressed: bool, pos: Vector2, index: int = 0) -> void:
	var e := InputEventScreenTouch.new()
	e.pressed = pressed
	e.position = pos
	e.index = index
	_input._unhandled_input(e)


func _drag(pos: Vector2, index: int = 0) -> void:
	var e := InputEventScreenDrag.new()
	e.position = pos
	e.index = index
	_input._unhandled_input(e)


func test_tap_fires_on_press_by_default() -> void:
	var taps := watch(_input.tapped)
	_touch(true, Vector2(10, 10))
	assert_eq(taps.size(), 1)
	_touch(false, Vector2(10, 10))
	assert_eq(taps.size(), 1)


func test_tap_on_release_mode() -> void:
	_input.tap_on_press = false
	var taps := watch(_input.tapped)
	_touch(true, Vector2(10, 10))
	assert_eq(taps.size(), 0)
	_touch(false, Vector2(10, 10))
	assert_eq(taps.size(), 1)


func test_second_finger_is_ignored() -> void:
	var taps := watch(_input.tapped)
	_touch(true, Vector2(10, 10), 0)
	_touch(true, Vector2(50, 50), 1)
	assert_eq(taps.size(), 1)


func test_swipe_detects_cardinal_direction() -> void:
	var swipes := watch(_input.swiped)
	_touch(true, Vector2(100, 100))
	_drag(Vector2(100, 120))
	assert_eq(swipes.size(), 0)
	_drag(Vector2(220, 110))
	assert_eq(swipes.size(), 1)
	assert_eq(swipes[0][0], Vector2i(1, 0))


func test_emulated_mouse_events_are_ignored() -> void:
	var taps := watch(_input.tapped)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.device = InputEvent.DEVICE_ID_EMULATION
	_input._unhandled_input(e)
	assert_eq(taps.size(), 0)


func test_real_mouse_click_taps() -> void:
	var taps := watch(_input.tapped)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	_input._unhandled_input(e)
	assert_eq(taps.size(), 1)


func test_disabled_input_emits_nothing() -> void:
	_input.enabled = false
	var taps := watch(_input.tapped)
	_touch(true, Vector2.ZERO)
	assert_eq(taps.size(), 0)


func test_hold_emits_after_threshold() -> void:
	var holds := watch(_input.hold_started)
	_touch(true, Vector2(5, 5))
	_input._process(_input.hold_min_duration + 0.01)
	assert_eq(holds.size(), 1)
