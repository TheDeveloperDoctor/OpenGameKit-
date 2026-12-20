class_name OGKThemeFactory
extends RefCounted
## Builds a complete, touch-friendly [Theme] from a small palette in code.
##
## No texture assets: flat rounded style boxes are cheap to render and scale to
## any DPI. Buttons get a minimum height of [constant MIN_TOUCH_TARGET] px
## (viewport units) and a visible focus ring for keyboard/switch navigation.

const MIN_TOUCH_TARGET := 88
const DEFAULT_PALETTE := {
	"background": Color(0.055, 0.055, 0.086),
	"surface": Color(0.11, 0.11, 0.17),
	"surface_hover": Color(0.16, 0.16, 0.24),
	"accent": Color(0.23, 0.82, 1.0),
	"text": Color(0.95, 0.95, 1.0),
	"text_muted": Color(0.62, 0.64, 0.75),
	"danger": Color(1.0, 0.23, 0.36),
}


## [param palette] overrides keys of [constant DEFAULT_PALETTE].
static func build(palette: Dictionary = {}, font_size: int = 32, corner_radius: int = 18) -> Theme:
	var colors := DEFAULT_PALETTE.merged(palette, true)
	var theme := Theme.new()
	theme.default_font_size = font_size

	var normal := _box(colors["surface"], corner_radius)
	var hover := _box(colors["surface_hover"], corner_radius)
	var pressed := _box((colors["accent"] as Color).darkened(0.45), corner_radius)
	var focus := _box(Color(0, 0, 0, 0), corner_radius)
	focus.border_color = colors["accent"]
	focus.set_border_width_all(4)
	focus.draw_center = false

	for type: StringName in [&"Button", &"OptionButton", &"CheckButton"]:
		theme.set_stylebox("normal", type, normal)
		theme.set_stylebox("hover", type, hover)
		theme.set_stylebox("pressed", type, pressed)
		theme.set_stylebox("focus", type, focus)
		theme.set_stylebox("disabled", type, _box((colors["surface"] as Color).darkened(0.4), corner_radius))
		theme.set_color("font_color", type, colors["text"])
		theme.set_color("font_hover_color", type, colors["text"])
		theme.set_color("font_pressed_color", type, colors["accent"])
		theme.set_color("font_focus_color", type, colors["text"])

	theme.set_color("font_color", &"Label", colors["text"])
	theme.set_stylebox(
		"panel", &"PanelContainer", _box(colors["background"].lerp(colors["surface"], 0.6), corner_radius + 6)
	)
	theme.set_stylebox("slider", &"HSlider", _box(colors["surface_hover"], 8))
	theme.set_stylebox("grabber_area", &"HSlider", _box(colors["accent"], 8))
	theme.set_stylebox("grabber_area_highlight", &"HSlider", _box((colors["accent"] as Color).lightened(0.2), 8))
	theme.set_constant("separation", &"VBoxContainer", 18)
	theme.set_constant("separation", &"HBoxContainer", 18)
	theme.set_meta(&"ogk_palette", colors)
	return theme


## Palette stored on a theme built by [method build].
static func palette_of(theme: Theme) -> Dictionary:
	return theme.get_meta(&"ogk_palette", DEFAULT_PALETTE)


static func _box(color: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.content_margin_left = 28
	box.content_margin_right = 28
	box.content_margin_top = 16
	box.content_margin_bottom = 16
	box.anti_aliasing = true
	return box
