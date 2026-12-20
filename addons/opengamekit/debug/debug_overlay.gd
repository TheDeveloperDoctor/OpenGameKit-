class_name OGKDebugOverlay
extends CanvasLayer
## On-screen performance readout (FPS, frame time, draw calls, nodes, memory).
##
## Refreshes a few times per second from a [Timer] rather than every frame,
## so leaving it on barely affects what it measures. Toggle with F3 or the
## [code]show_fps[/code] setting.

const LAYER := 120
const REFRESH_SECONDS := 0.25
const TOGGLE_KEY := KEY_F3

var _label: Label
var _timer: Timer


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label = Label.new()
	_label.position = Vector2(8, 8)
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 4)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	_timer = Timer.new()
	_timer.wait_time = REFRESH_SECONDS
	_timer.timeout.connect(_refresh)
	add_child(_timer)
	set_overlay_visible(visible)


func set_overlay_visible(value: bool) -> void:
	visible = value
	if _timer == null:
		return
	if value:
		_refresh()
		_timer.start()
	else:
		_timer.stop()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == TOGGLE_KEY:
		set_overlay_visible(not visible)


func _refresh() -> void:
	var s := OGKPerfMonitor.engine_snapshot()
	var fps := float(s["fps"])
	_label.text = (
		"FPS %d  (%.1f ms)\nprocess %.2f ms\ndraw calls %d\nnodes %d\nmem %.1f MB"
		% [fps, 1000.0 / maxf(fps, 1.0), s["process_ms"], s["draw_calls"], s["nodes"], s["static_memory_mb"]]
	)
