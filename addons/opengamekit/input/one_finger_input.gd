class_name OGKOneFingerInput
extends Node
## Unified one-finger gestures from touch, mouse and keyboard.
##
## Tracks only the first finger down (extra fingers are ignored), so a game
## designed with this node is playable one-handed. Emits [signal tapped] on
## press by default — waiting for release adds ~80–150 ms of perceived lag in
## arcade games. Keyboard [code]ui_accept[/code] maps to a tap at the screen
## centre for accessibility (switch devices, keyboards, TV remotes).
## [br][br]
## Uses [method Node._unhandled_input], so UI controls consume their touches first.

signal pressed(position: Vector2)
signal tapped(position: Vector2)
signal swiped(direction: Vector2i, start_position: Vector2)
signal hold_started(position: Vector2)
signal released(position: Vector2, duration: float)

## Emit [signal tapped] on finger down (true) or on a short release (false).
@export var tap_on_press: bool = true
@export var swipe_min_distance: float = 64.0
@export var tap_max_duration: float = 0.3
@export var hold_min_duration: float = 0.45
@export var enabled: bool = true
@export var keyboard_taps: bool = true

var _down: bool = false
var _touch_index: int = -1
var _start_position: Vector2 = Vector2.ZERO
var _last_position: Vector2 = Vector2.ZERO
var _held_time: float = 0.0
var _hold_emitted: bool = false
var _swiped: bool = false


func _ready() -> void:
	set_process(false)


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		_on_contact(touch.pressed, touch.position, touch.index)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index:
			_on_move(drag.position)
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT and not _is_emulated(button):
			_on_contact(button.pressed, button.position, 0)
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if _down and not _is_emulated(motion):
			_on_move(motion.position)
	elif keyboard_taps and event.is_action_pressed("ui_accept") and not event.is_echo():
		var centre := get_viewport().get_visible_rect().size * 0.5
		pressed.emit(centre)
		tapped.emit(centre)
	else:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_held_time += delta
	if not _hold_emitted and not _swiped and _held_time >= hold_min_duration:
		_hold_emitted = true
		hold_started.emit(_last_position)


## Cancels the current gesture (e.g. when the game pauses mid-touch).
func cancel() -> void:
	_down = false
	_touch_index = -1
	set_process(false)


func _on_contact(is_pressed: bool, position: Vector2, index: int) -> void:
	if is_pressed:
		if _down:
			return
		_down = true
		_touch_index = index
		_start_position = position
		_last_position = position
		_held_time = 0.0
		_hold_emitted = false
		_swiped = false
		set_process(true)
		pressed.emit(position)
		if tap_on_press:
			tapped.emit(position)
		return
	if not _down or index != _touch_index:
		return
	var duration := _held_time
	var was_tap := not _swiped and not _hold_emitted and duration <= tap_max_duration
	cancel()
	if was_tap and not tap_on_press:
		tapped.emit(position)
	released.emit(position, duration)


func _on_move(position: Vector2) -> void:
	_last_position = position
	if _swiped:
		return
	var delta := position - _start_position
	if delta.length() < swipe_min_distance:
		return
	_swiped = true
	var direction := (
		Vector2i(signi(int(delta.x)), 0) if absf(delta.x) > absf(delta.y) else Vector2i(0, signi(int(delta.y)))
	)
	swiped.emit(direction, _start_position)


## Mouse events synthesized from touch would double-count taps on phones.
static func _is_emulated(event: InputEvent) -> bool:
	return event.device == InputEvent.DEVICE_ID_EMULATION
