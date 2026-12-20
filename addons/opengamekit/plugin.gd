@tool
extends EditorPlugin
## Registers the OGK service autoload when the plugin is enabled in a project
## that copied the addon (the OpenGameKit repo itself declares it in project.godot).

const AUTOLOAD_NAME := "OGK"
const AUTOLOAD_PATH := "res://addons/opengamekit/core/ogk.gd"


func _enable_plugin() -> void:
	if not ProjectSettings.has_setting("autoload/" + AUTOLOAD_NAME):
		add_autoload_singleton(AUTOLOAD_NAME, AUTOLOAD_PATH)


func _disable_plugin() -> void:
	remove_autoload_singleton(AUTOLOAD_NAME)
