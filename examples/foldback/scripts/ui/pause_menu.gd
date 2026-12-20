class_name FoldbackPauseMenu
extends FoldbackOverlay
## Pause overlay with resume, settings (framework panel) and quit.

signal resumed
signal quit_requested

var _column_items: Array[Control] = []
var _settings_holder: CenterContainer


func _build() -> Array[Control]:
	_column_items = [
		OGKUIKit.label("PAUSE_TITLE", 56),
		OGKUIKit.button("PAUSE_RESUME", _on_resume),
		OGKUIKit.button("MENU_SETTINGS", _open_settings),
		OGKUIKit.button("PAUSE_QUIT", _on_quit),
	]
	return _column_items


func _on_resume() -> void:
	_click()
	resumed.emit()


func _on_quit() -> void:
	_click()
	quit_requested.emit()


func close() -> void:
	_close_settings()
	super.close()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		resumed.emit()


func _open_settings() -> void:
	_click()
	var panel := OGKSettingsPanel.new()
	panel.setup(OGK.settings)
	panel.closed.connect(_close_settings)
	_settings_holder = CenterContainer.new()
	_settings_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings_holder.add_child(panel)
	_root.add_child(_settings_holder)
	for item in _column_items:
		item.visible = false
	OGKUIKit.focus_first(panel)


func _close_settings() -> void:
	if _settings_holder == null:
		return
	_settings_holder.queue_free()
	_settings_holder = null
	OGK.flush()
	for item in _column_items:
		item.visible = true
