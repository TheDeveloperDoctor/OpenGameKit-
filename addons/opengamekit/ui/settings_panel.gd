class_name OGKSettingsPanel
extends PanelContainer
## Settings screen generated from [OGKSettings] definitions.
##
## Floats with min/max become sliders, bools become toggles, settings with
## [code]choices[/code] become option buttons. Labels are translation keys.
## Changes apply immediately; [signal closed] fires from the Back button so the
## owner can flush the save file.

signal closed

const SLIDER_STEP := 0.05

var _settings: OGKSettings


## Builds the panel for [param settings]. Call before adding it to the tree.
func setup(settings: OGKSettings, title: String = "SETTINGS_TITLE") -> void:
	_settings = settings
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(560, 0)
	add_child(column)
	column.add_child(OGKUIKit.label(title, 44))
	for def in settings.definitions():
		var meta: Dictionary = def["meta"]
		if meta.get("hidden", false):
			continue
		column.add_child(_row_for(def))
	column.add_child(OGKUIKit.button("UI_BACK", func() -> void: closed.emit()))


func _row_for(def: Dictionary) -> Control:
	var key: StringName = def["key"]
	var meta: Dictionary = def["meta"]
	var label_text: String = meta.get("label", String(key))
	if meta.has("choices"):
		return _choice_row(key, label_text, meta["choices"])
	match typeof(def["default"]):
		TYPE_BOOL:
			return _toggle_row(key, label_text)
		TYPE_FLOAT, TYPE_INT:
			return _slider_row(key, label_text, meta)
	push_warning("OGKSettingsPanel: no widget for %s" % key)
	return Control.new()


func _toggle_row(key: StringName, label_text: String) -> Control:
	var toggle := CheckButton.new()
	toggle.text = label_text
	toggle.button_pressed = _settings.get_value(key)
	toggle.custom_minimum_size = Vector2(0, OGKThemeFactory.MIN_TOUCH_TARGET)
	toggle.toggled.connect(func(on: bool) -> void: _settings.set_value(key, on))
	return toggle


func _slider_row(key: StringName, label_text: String, meta: Dictionary) -> Control:
	var row := VBoxContainer.new()
	var caption := Label.new()
	caption.text = label_text
	row.add_child(caption)
	var slider := HSlider.new()
	slider.min_value = float(meta.get("min", 0.0))
	slider.max_value = float(meta.get("max", 1.0))
	slider.step = float(meta.get("step", SLIDER_STEP))
	slider.value = float(_settings.get_value(key))
	slider.custom_minimum_size = Vector2(0, 56)
	slider.focus_mode = Control.FOCUS_ALL
	slider.value_changed.connect(func(v: float) -> void: _settings.set_value(key, v))
	row.add_child(slider)
	return row


func _choice_row(key: StringName, label_text: String, choices: Array) -> Control:
	var row := VBoxContainer.new()
	var caption := Label.new()
	caption.text = label_text
	row.add_child(caption)
	var option := OptionButton.new()
	option.custom_minimum_size = Vector2(0, OGKThemeFactory.MIN_TOUCH_TARGET)
	var current := String(_settings.get_value(key))
	for i in choices.size():
		option.add_item(String(choices[i]), i)
		if String(choices[i]) == current:
			option.select(i)
	option.item_selected.connect(func(i: int) -> void: _settings.set_value(key, String(choices[i])))
	row.add_child(option)
	return row
