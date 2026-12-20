class_name FoldbackHud
extends CanvasLayer
## Score, multiplier, combo timer, best score, pause button and achievement toasts.

signal pause_pressed

const TOAST_SECONDS := 2.2
const TOAST_BOTTOM_MARGIN := 200.0

var reduced_motion: bool = false

var _score: Label
var _multiplier: Label
var _best: Label
var _combo_bar: ProgressBar
var _toast: Label
var _last_multiplier: int = 1


func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = FoldbackSetup.theme()
	add_child(root)
	var safe := OGKSafeAreaContainer.new()
	root.add_child(safe)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe.add_child(column)
	column.add_child(_top_row())
	_score = OGKUIKit.label("0", 84)
	column.add_child(_score)
	_multiplier = OGKUIKit.label("", 40, FoldbackLayout.COLOR_ACTIVE)
	column.add_child(_multiplier)
	_combo_bar = ProgressBar.new()
	_combo_bar.show_percentage = false
	_combo_bar.custom_minimum_size = Vector2(240, 8)
	_combo_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_combo_bar.max_value = 1.0
	_combo_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_combo_bar)
	_toast = OGKUIKit.label("", 30, FoldbackLayout.COLOR_GEM)
	_toast.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_toast.offset_top = -TOAST_BOTTOM_MARGIN - 60.0
	_toast.offset_bottom = -TOAST_BOTTOM_MARGIN
	_toast.visible = false
	root.add_child(_toast)


func _top_row() -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_best = OGKUIKit.label("", 28, Color(1, 1, 1, 0.6))
	_best.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_best.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_best)
	var pause := OGKUIKit.button("II", func() -> void: pause_pressed.emit())
	pause.tooltip_text = tr("HUD_PAUSE")
	pause.custom_minimum_size = Vector2(OGKThemeFactory.MIN_TOUCH_TARGET, OGKThemeFactory.MIN_TOUCH_TARGET)
	pause.size_flags_horizontal = Control.SIZE_SHRINK_END
	pause.focus_mode = Control.FOCUS_NONE
	row.add_child(pause)
	return row


func set_score(score: int, multiplier: int) -> void:
	_score.text = str(score)
	_multiplier.text = "x%d" % multiplier if multiplier > 1 else ""
	if multiplier > _last_multiplier:
		OGKUIKit.pop(_multiplier, 0.5, 0.25, reduced_motion)
	_last_multiplier = multiplier


func set_best(best: int) -> void:
	_best.text = tr("HUD_BEST") % best


## 0..1 remaining combo time; hidden when there is no combo.
func set_combo_time(ratio: float, active: bool) -> void:
	_combo_bar.modulate.a = 1.0 if active else 0.0
	_combo_bar.value = ratio


func toast(text: String) -> void:
	_toast.text = text
	OGKUIKit.fade_in(_toast, 0.2, reduced_motion)
	get_tree().create_timer(TOAST_SECONDS).timeout.connect(func() -> void: _toast.visible = false)
