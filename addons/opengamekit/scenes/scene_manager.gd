class_name OGKSceneManager
extends Node
## Scene changes with a fade transition and a loading indicator.
##
## Uses threaded loading where the platform supports it so large scenes don't
## freeze the fade. The "loading" label appears only if loading takes longer
## than [member loading_label_delay] — no fake loading screens.
## [codeblock]
## OGK.scenes.change_scene("res://game/game.tscn")
## await OGK.scenes.fade(func() -> void: _reset_level())  # in-scene transition
## [/codeblock]

signal scene_changed(path: String)

const LAYER := 100

@export var fade_duration: float = 0.22
@export var loading_label_delay: float = 0.3
@export var fade_color: Color = Color(0.03, 0.03, 0.05)

var _layer: CanvasLayer
var _curtain: ColorRect
var _loading_label: Label
var _busy: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = LAYER
	add_child(_layer)
	_curtain = ColorRect.new()
	_curtain.color = fade_color
	_curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain.modulate.a = 0.0
	_layer.add_child(_curtain)
	_loading_label = Label.new()
	_loading_label.text = "LOADING"
	_loading_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_loading_label.visible = false
	_layer.add_child(_loading_label)


func is_busy() -> bool:
	return _busy


## Fades out, loads [param path], swaps scenes, fades in.
func change_scene(path: String) -> void:
	if _busy:
		push_warning("OGKSceneManager: transition already running, ignoring %s" % path)
		return
	_busy = true
	await _fade_to(1.0)
	var packed := await _load(path)
	if packed == null:
		push_error("OGKSceneManager: failed to load %s" % path)
	else:
		get_tree().change_scene_to_packed(packed)
		await get_tree().process_frame
	await _fade_to(0.0)
	_busy = false
	if packed != null:
		scene_changed.emit(path)


## Fades out, runs [param between] (e.g. reset a level), fades back in.
func fade(between: Callable, duration_scale: float = 1.0) -> void:
	if _busy:
		between.call()
		return
	_busy = true
	await _fade_to(1.0, duration_scale)
	between.call()
	await _fade_to(0.0, duration_scale)
	_busy = false


func _fade_to(alpha: float, duration_scale: float = 1.0) -> void:
	_curtain.mouse_filter = Control.MOUSE_FILTER_STOP if alpha > 0.0 else Control.MOUSE_FILTER_IGNORE
	var duration := fade_duration * duration_scale
	if duration <= 0.0:
		_curtain.modulate.a = alpha
		return
	var tween := create_tween()
	tween.tween_property(_curtain, "modulate:a", alpha, duration)
	await tween.finished


func _load(path: String) -> PackedScene:
	if not ResourceLoader.exists(path):
		return null
	if not _supports_threads():
		return load(path) as PackedScene
	var err := ResourceLoader.load_threaded_request(path)
	if err != OK:
		return null
	var started := Time.get_ticks_msec()
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		var waited := (Time.get_ticks_msec() - started) / 1000.0
		_loading_label.visible = waited > loading_label_delay
		await get_tree().process_frame
	_loading_label.visible = false
	return ResourceLoader.load_threaded_get(path) as PackedScene


static func _supports_threads() -> bool:
	return not OS.has_feature("web") or OS.has_feature("threads")
