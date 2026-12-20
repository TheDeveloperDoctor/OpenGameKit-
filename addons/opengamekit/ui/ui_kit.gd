class_name OGKUIKit
extends RefCounted
## Helpers for building accessible menus and animating them consistently.
##
## Animations respect a [code]reduced_motion[/code] flag: they finish instantly
## instead of tweening.


## Creates a full-width button that meets the minimum touch target.
static func button(text: String, on_pressed: Callable, min_height: int = OGKThemeFactory.MIN_TOUCH_TARGET) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, min_height)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(on_pressed)
	return b


## Creates a centred label with an optional font size and colour.
static func label(text: String, font_size: int = 0, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if font_size > 0:
		l.add_theme_font_size_override("font_size", font_size)
	if color != Color.WHITE:
		l.add_theme_color_override("font_color", color)
	return l


## A vertical box of [param children] centred in the parent, max [param width] wide.
static func centered_column(children: Array[Control], width: float = 560.0) -> CenterContainer:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(width, 0)
	center.add_child(column)
	for child in children:
		column.add_child(child)
	return center


## Fades [param control] in from transparent and slightly below.
static func fade_in(control: CanvasItem, duration: float = 0.25, reduced_motion: bool = false) -> void:
	control.visible = true
	if reduced_motion or duration <= 0.0:
		control.modulate.a = 1.0
		return
	control.modulate.a = 0.0
	var tween := control.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, "modulate:a", 1.0, duration)


## Scale "pop" for score/combo feedback. Pivot is set to the control's centre.
static func pop(control: Control, strength: float = 0.25, duration: float = 0.18, reduced_motion: bool = false) -> void:
	if reduced_motion:
		return
	control.pivot_offset = control.size * 0.5
	control.scale = Vector2.ONE * (1.0 + strength)
	var tween := control.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, "scale", Vector2.ONE, duration)


## Moves keyboard/gamepad focus to the first focusable descendant.
static func focus_first(root: Node) -> void:
	for child in root.find_children("*", "Control", true, false):
		var control := child as Control
		if control.focus_mode == Control.FOCUS_ALL and control.is_visible_in_tree():
			control.grab_focus()
			return
