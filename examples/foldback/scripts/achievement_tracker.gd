class_name FoldbackAchievementTracker
extends RefCounted
## Turns gameplay events on [member OGK.events] into achievement progress.
## Gameplay code never references achievements directly.

const EVENT_FOLD := &"foldback.fold"
const EVENT_GEM := &"foldback.gem"
const EVENT_RUN_ENDED := &"foldback.run_ended"

var _achievements: OGKAchievements


func _init(bus: OGKEventBus, achievements: OGKAchievements) -> void:
	_achievements = achievements
	bus.subscribe(EVENT_FOLD, _on_fold)
	bus.subscribe(EVENT_GEM, _on_gem)
	bus.subscribe(EVENT_RUN_ENDED, _on_run_ended)


func disconnect_from(bus: OGKEventBus) -> void:
	bus.unsubscribe(EVENT_FOLD, _on_fold)
	bus.unsubscribe(EVENT_GEM, _on_gem)
	bus.unsubscribe(EVENT_RUN_ENDED, _on_run_ended)


func _on_fold(_payload: Dictionary) -> void:
	_achievements.add_progress(&"first_fold")


func _on_gem(_payload: Dictionary) -> void:
	_achievements.add_progress(&"gems_100")


## payload: {time: float, clutches: int, best_combo: int}
func _on_run_ended(payload: Dictionary) -> void:
	var seconds := int(payload.get("time", 0.0))
	_achievements.report_max(&"survivor_30", seconds)
	_achievements.report_max(&"survivor_60", seconds)
	_achievements.report_max(&"clutch_10", int(payload.get("clutches", 0)))
	_achievements.report_max(&"combo_20", int(payload.get("best_combo", 0)))
