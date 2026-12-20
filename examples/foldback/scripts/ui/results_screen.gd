class_name FoldbackResults
extends FoldbackOverlay
## End-of-run summary. Retry is the primary, focused action (instant restart).
## Buttons ignore input for [constant INPUT_GUARD_SECONDS] so a panic tap at the
## moment of death doesn't skip the results; this is a debounce, not a wait.

signal retry_requested
signal menu_requested

const INPUT_GUARD_SECONDS := 0.35

var _score: Label
var _new_best: Label
var _stats: Label
var _seed: Label
var _buttons: Array[Button] = []


func _build() -> Array[Control]:
	_score = OGKUIKit.label("0", 110)
	_new_best = OGKUIKit.label("RESULTS_NEW_BEST", 40, FoldbackLayout.COLOR_GEM)
	_stats = OGKUIKit.label("", 28, Color(1, 1, 1, 0.75))
	_seed = OGKUIKit.label("", 20, Color(1, 1, 1, 0.35))
	var retry := OGKUIKit.button("RESULTS_RETRY", _on_retry)
	var menu := OGKUIKit.button("RESULTS_MENU", _on_menu)
	_buttons = [retry, menu]
	return [
		OGKUIKit.label("RESULTS_TITLE", 48, FoldbackLayout.COLOR_HAZARD), _score, _new_best, _stats, retry, menu, _seed
	]


## Fills in the run summary. [param stats]: time, gems, clutches, best_combo, seed.
func show_results(score: int, new_best: bool, stats: Dictionary) -> void:
	_score.text = str(score)
	_new_best.visible = new_best
	_stats.text = tr("RESULTS_STATS") % [stats["time"], stats["gems"], stats["clutches"], stats["best_combo"]]
	_seed.text = "seed %d" % stats["seed"]
	for b in _buttons:
		b.disabled = true
	open()
	get_tree().create_timer(INPUT_GUARD_SECONDS, true).timeout.connect(_enable_buttons)


func _on_retry() -> void:
	_click()
	retry_requested.emit()


func _on_menu() -> void:
	_click()
	menu_requested.emit()


func _enable_buttons() -> void:
	for b in _buttons:
		b.disabled = false
	if visible:
		_buttons[0].grab_focus()
