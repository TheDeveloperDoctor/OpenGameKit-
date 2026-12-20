extends Node
## OGK autoload: owns the shared service instances for a game.
##
## Every system is a plain class usable without this autoload (that is how the
## tests use them). The autoload only wires the common ones together:
## [codeblock]
## OGK.events.emit(&"player.died", {"score": 120})
## OGK.audio.play(&"gem")
## OGK.settings.get_value(&"sfx_volume")
## OGK.scenes.change_scene("res://game.tscn")
## OGK.flush()   # persist settings, scores, achievements
## [/codeblock]

const SAVE_PATH := "user://ogk_save.json"
const SAVE_VERSION := 1
## Command-line override used by tests/CI so they never touch a player's save:
## [code]godot ... -- --ogk-save-path=user://ogk_test_save.json[/code]
const SAVE_PATH_ARG := "--ogk-save-path="

var events := OGKEventBus.new()
var save: OGKSaveStore
var settings: OGKSettings
var achievements: OGKAchievements
var audio: OGKAudioManager
var scenes: OGKSceneManager
var debug_overlay: OGKDebugOverlay

## Callable(id: StringName) → Callable applying that setting; extend for game settings.
var _setting_appliers: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	save = OGKSaveStore.new(_save_path(), SAVE_VERSION)
	var err := save.load_data()
	if err != OK:
		push_warning("OGK: save data could not be loaded (%s); starting fresh" % error_string(err))
	settings = OGKSettings.new(save)
	achievements = OGKAchievements.new(save)
	audio = OGKAudioManager.new()
	audio.name = "Audio"
	add_child(audio)
	scenes = OGKSceneManager.new()
	scenes.name = "Scenes"
	add_child(scenes)
	debug_overlay = OGKDebugOverlay.new()
	debug_overlay.name = "DebugOverlay"
	debug_overlay.visible = false
	add_child(debug_overlay)
	_register_core_settings()
	settings.changed.connect(_apply_setting)
	for def in settings.definitions():
		_apply_setting(def["key"], def["value"])


## Writes all persisted state to disk. Call at run end and when the app pauses.
func flush() -> void:
	var err := save.save_data()
	if err != OK:
		push_error("OGK: failed to write save data: %s" % error_string(err))


## Registers [param applier] (func(value: Variant) -> void) to run whenever
## setting [param key] changes, and applies the current value immediately.
func on_setting(key: StringName, applier: Callable) -> void:
	_setting_appliers[key] = applier
	if settings.has(key):
		applier.call(settings.get_value(key))


## Shorthand used by gameplay code: vibrate only if the player enabled haptics.
func haptic(duration_ms: int) -> void:
	if settings.get_value(&"haptics"):
		OGKPlatform.vibrate(duration_ms)


func reduced_motion() -> bool:
	return settings.get_value(&"reduced_motion")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		flush()


static func _save_path() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(SAVE_PATH_ARG):
			return arg.trim_prefix(SAVE_PATH_ARG)
	return SAVE_PATH


func _register_core_settings() -> void:
	settings.register(&"master_volume", 1.0, {"label": "SETTINGS_MASTER"})
	settings.register(&"sfx_volume", 1.0, {"label": "SETTINGS_SFX"})
	settings.register(&"music_volume", 0.8, {"label": "SETTINGS_MUSIC", "hidden": true})
	settings.register(&"haptics", true, {"label": "SETTINGS_HAPTICS"})
	settings.register(&"reduced_motion", false, {"label": "SETTINGS_REDUCED_MOTION"})
	settings.register(&"show_fps", false, {"label": "SETTINGS_SHOW_FPS"})
	var locales: Array = [OGKLocale.AUTO]
	locales.append_array(Array(OGKLocale.available()))
	settings.register(&"locale", OGKLocale.AUTO, {"label": "SETTINGS_LANGUAGE", "choices": locales})


func _apply_setting(key: StringName, value: Variant) -> void:
	match key:
		&"master_volume":
			audio.set_bus_volume(OGKAudioManager.BUS_MASTER, value)
		&"sfx_volume":
			audio.set_bus_volume(OGKAudioManager.BUS_SFX, value)
		&"music_volume":
			audio.set_bus_volume(OGKAudioManager.BUS_MUSIC, value)
		&"show_fps":
			debug_overlay.set_overlay_visible(value)
		&"locale":
			OGKLocale.apply(value)
	var applier: Callable = _setting_appliers.get(key, Callable())
	if applier.is_valid():
		applier.call(value)
