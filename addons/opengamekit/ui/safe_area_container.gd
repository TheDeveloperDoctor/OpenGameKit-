class_name OGKSafeAreaContainer
extends MarginContainer
## Keeps children clear of notches, rounded corners and gesture bars on phones.
##
## Fills its parent and applies [method OGKPlatform.safe_area_insets] plus a
## constant [member padding]. Re-applies when the viewport size changes
## (rotation, foldables, split screen).

@export var padding: int = 24


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_apply)
	_apply()


func _apply() -> void:
	var insets := OGKPlatform.safe_area_insets(get_viewport())
	add_theme_constant_override("margin_left", padding + int(insets.x))
	add_theme_constant_override("margin_top", padding + int(insets.y))
	add_theme_constant_override("margin_right", padding + int(insets.z))
	add_theme_constant_override("margin_bottom", padding + int(insets.w))
