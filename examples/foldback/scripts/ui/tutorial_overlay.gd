class_name FoldbackTutorial
extends FoldbackOverlay
## First-run instructions. Taps pass through to the game, which starts the run.

var _start: Label
var _pulse: Tween


func _build() -> Array[Control]:
	_start = OGKUIKit.label("TUTORIAL_START", 34, FoldbackLayout.COLOR_ACTIVE)
	return [
		OGKUIKit.label("TUTORIAL_LINE_1", 44),
		OGKUIKit.label("TUTORIAL_LINE_2", 30, Color(1, 1, 1, 0.8)),
		OGKUIKit.label("TUTORIAL_LINE_3", 30, Color(1, 1, 1, 0.8)),
		_start,
	]


func open() -> void:
	super.open()
	if reduced_motion:
		return
	_pulse = _start.create_tween().set_loops()
	_pulse.tween_property(_start, "modulate:a", 0.35, 0.6)
	_pulse.tween_property(_start, "modulate:a", 1.0, 0.6)


func close() -> void:
	if _pulse:
		_pulse.kill()
	super.close()


func _dim_mouse_filter() -> Control.MouseFilter:
	return Control.MOUSE_FILTER_IGNORE
