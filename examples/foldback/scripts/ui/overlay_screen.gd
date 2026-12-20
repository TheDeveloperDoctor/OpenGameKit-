class_name FoldbackOverlay
extends CanvasLayer
## Base for full-screen overlays (tutorial, pause, results): a dimmed
## background with a centred column, themed and safe-area aware.
## Subclasses implement [method _build].

const DIM := Color(0.02, 0.02, 0.04, 0.78)

var reduced_motion: bool = false
var _root: Control


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.theme = FoldbackSetup.theme()
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = _dim_mouse_filter()
	_root.add_child(dim)
	var safe := OGKSafeAreaContainer.new()
	_root.add_child(safe)
	safe.add_child(OGKUIKit.centered_column(_build()))
	visible = false


func open() -> void:
	visible = true
	OGKUIKit.fade_in(_root, 0.2, reduced_motion)
	OGKUIKit.focus_first(_root)


func close() -> void:
	visible = false


## Returns the controls for the centred column.
func _build() -> Array[Control]:
	return []


## Overlays that should let taps reach the game return MOUSE_FILTER_IGNORE.
func _dim_mouse_filter() -> Control.MouseFilter:
	return Control.MOUSE_FILTER_STOP


func _click() -> void:
	OGK.audio.play(&"ui")
