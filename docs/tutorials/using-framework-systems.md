# Recipes: using the framework systems

Short, copy-ready examples for each framework system. The signatures come from the source in
`addons/opengamekit/`. Every class also has a generated page in [docs/api](../api/README.md).

Most systems are plain classes you create with `.new()`. The `OGK` autoload holds one shared
instance of the common ones: `OGK.events`, `OGK.save`, `OGK.settings`, `OGK.achievements`,
`OGK.audio`, `OGK.scenes` and `OGK.debug_overlay`.

## OGKEventBus: decoupled events

```gdscript
func subscribe(event: StringName, listener: Callable) -> void
func unsubscribe(event: StringName, listener: Callable) -> void
func emit(event: StringName, payload: Dictionary = {}) -> void
func listener_count(event: StringName) -> int
func clear() -> void
```

```gdscript
OGK.events.subscribe(&"player.died", _on_player_died)
OGK.events.emit(&"player.died", {"score": 120})

func _on_player_died(payload: Dictionary) -> void:
	print(payload["score"])
```

Every listener receives one `Dictionary`. Duplicate subscriptions are ignored. Listeners whose
object was freed are removed automatically the next time the event is emitted. If an object
subscribes and then lives on, unsubscribe in `_exit_tree()`, as `FoldbackAchievementTracker.disconnect_from()` does.

## OGKStateMachine: run states without a node per state

```gdscript
signal state_changed(from: StringName, to: StringName)
func add_state(state: StringName, enter: Callable = Callable(), update: Callable = Callable(), exit: Callable = Callable()) -> OGKStateMachine
func allow(from: StringName, to: StringName) -> OGKStateMachine
func start(state: StringName) -> void
func transition_to(to: StringName) -> bool
func update(delta: float) -> void
func is_in(state: StringName) -> bool
```

From `examples/foldback/scripts/game.gd`:

```gdscript
var fsm := OGKStateMachine.new()

func _build_states() -> void:
	fsm.add_state(&"playing", _on_play, _tick_playing)
	fsm.add_state(&"paused", _on_paused, Callable(), _pause.close)
	fsm.add_state(&"dead")
	fsm.allow(&"playing", &"paused").allow(&"paused", &"playing").allow(&"playing", &"dead")

func _process(delta: float) -> void:
	fsm.update(delta)
```

Once any `allow()` exists, only declared transitions are legal. `transition_to()` returns `false`
and warns on an illegal one. Members: `current`, `previous`, `time_in_state`.

## OGKObjectPool: no instancing during play

```gdscript
func _init(factory: Callable, parent: Node, prewarm: int = 0, max_pool_size: int = 256) -> void
func acquire() -> Node
func release(node: Node) -> void
func release_all() -> void
func active_count() -> int
func free_count() -> int
func active_nodes() -> Array[Node]
```

```gdscript
var _pool: OGKObjectPool

func _ready() -> void:
	_pool = OGKObjectPool.new(func() -> Node: return SPARK.instantiate(), self, 8, 32)

func spark_at(at: Vector2) -> void:
	var spark := _pool.acquire() as Node2D
	spark.position = at
	get_tree().create_timer(0.5, false).timeout.connect(_pool.release.bind(spark))
```

Released nodes are hidden and get `PROCESS_MODE_DISABLED`. Add `on_pool_acquire()` and
`on_pool_release()` methods to a pooled node to reset its state. Above `max_size`, released nodes
are freed.

## OGKSaveStore and OGKSettings: persistence

```gdscript
# OGKSaveStore
func _init(file_path: String, data_version: int = 1) -> void
func load_data() -> Error
func save_data() -> Error
func get_value(key: String, default_value: Variant = null) -> Variant
func get_int(key: String, default_value: int = 0) -> int
func get_float(key: String, default_value: float = 0.0) -> float
func get_dict(key: String) -> Dictionary
func set_value(key: String, value: Variant) -> void
func add_migration(from_version: int, migrate: Callable) -> void
```

```gdscript
OGK.save.set_value("tutorial_done", true)
OGK.flush()                                   # writes user://ogk_save.json atomically
var coins := OGK.save.get_int("coins")        # JSON numbers: always use get_int/get_float
```

A migration from version 1 to 2 (when you create the store with `data_version = 2`):

```gdscript
store.add_migration(1, func(data: Dictionary) -> Dictionary:
	data["coins"] = data.get("gold", 0)
	data.erase("gold")
	return data)
```

```gdscript
# OGKSettings
signal changed(key: StringName, value: Variant)
func register(key: StringName, default_value: Variant, meta: Dictionary = {}) -> void
func get_value(key: StringName) -> Variant
func set_value(key: StringName, value: Variant) -> bool
func definitions() -> Array[Dictionary]
func reset_to_defaults() -> void
```

```gdscript
OGK.settings.register(&"path_preview", true, {"label": "SETTINGS_PATH_PREVIEW"})
OGK.on_setting(&"path_preview", func(on: bool) -> void: _world.path_preview_enabled = on)
```

The default's type is enforced, so `set_value(&"haptics", "yes")` returns `false`.
`OGK.on_setting(key, applier)` calls `applier` now and on every change. Core settings registered by
the autoload: `master_volume`, `sfx_volume`, `music_volume` (hidden: there is no music system),
`haptics`, `reduced_motion`, `show_fps` and `locale`. Metadata keys: `label` (translation key),
`min`, `max`, `step`, `choices` and `hidden`.

## OGKHighScoreTable: local top scores

```gdscript
func _init(store: OGKSaveStore = null, key: String = "high_scores", max_entries: int = 10) -> void
func submit(score: int, meta: Dictionary = {}) -> int    # rank (0-based) or -1
func best() -> int
func is_new_best(score: int) -> bool
func entries() -> Array[Dictionary]                     # {score, time, meta}
func clear() -> void
```

```gdscript
var scores := OGKHighScoreTable.new(OGK.save, "my_game_scores", 10)
var new_best := scores.is_new_best(score)               # check before submitting
scores.submit(score, {"seed": seed_value})
OGK.flush()
```

Scores are local only. Online leaderboards are not implemented.

## OGKAchievements: local achievements

```gdscript
signal unlocked(id: StringName, definition: Dictionary)
func define(id: StringName, title: String, description: String, target: int = 1, hidden: bool = false) -> void
func add_progress(id: StringName, amount: int = 1) -> void
func report_max(id: StringName, value: int) -> void
func unlock(id: StringName) -> void
func is_unlocked(id: StringName) -> bool
func all() -> Array[Dictionary]
```

```gdscript
OGK.achievements.define(&"gems_100", "ACH_GEMS_100", "ACH_GEMS_100_DESC", 100)
OGK.achievements.add_progress(&"gems_100")            # running total
OGK.achievements.report_max(&"survivor_60", seconds)   # best in a single run
OGK.achievements.unlocked.connect(func(id: StringName, def: Dictionary) -> void: _hud.toast(tr(def["title"])))
```

Feed achievements from `OGK.events` rather than from gameplay code (see `FoldbackAchievementTracker`).
Platform achievement services (Google Play Games, Game Center) are not integrated.

## OGKAudioManager and OGKSfxSynth: sound without asset files

```gdscript
# OGKAudioManager (OGK.audio)
func register(sound_name: StringName, stream: AudioStream) -> void
func play(sound_name: StringName, pitch_jitter: float = 0.0, volume_db: float = 0.0) -> void
func set_bus_volume(bus: StringName, linear: float) -> void
func stop_all() -> void
# OGKSfxSynth
static func generate(params: Dictionary) -> AudioStreamWAV
```

```gdscript
OGK.audio.register(&"gem", OGKSfxSynth.generate({"wave": "square", "freq": 988.0, "freq_end": 1480.0, "duration": 0.09, "volume": 0.3}))
OGK.audio.play(&"gem", 0.03)   # ±3 % pitch variation
```

`OGKSfxSynth` parameters: `wave` (`sine`, `square`, `triangle`, `saw`, `noise`), `freq`, `freq_end`,
`duration` (at most 2 s), `attack`, `volume`, `seed` and `mix_rate`. Output is deterministic.
`OGKAudioManager` plays through a fixed pool of `voice_count` voices (default 8) on the `SFX` bus.
When all voices are busy, the oldest sound is cut off. You can register any `AudioStream`, such
as an imported `.ogg` file, but there is no music player or crossfading.

## OGKSceneManager: scene changes with a fade

```gdscript
signal scene_changed(path: String)
func change_scene(path: String) -> void
func fade(between: Callable, duration_scale: float = 1.0) -> void
func is_busy() -> bool
```

```gdscript
OGK.scenes.change_scene("res://game/game.tscn")
await OGK.scenes.fade(func() -> void: _reset_level())
```

Loading uses threads when the platform supports them. A "LOADING" label appears only when loading
takes longer than `loading_label_delay` (0.3 s). A `change_scene()` call during a transition is
ignored with a warning. A `fade()` call during a transition runs its callable at once, without a fade.

## OGKOneFingerInput: tap, swipe, hold

```gdscript
signal pressed(position: Vector2)
signal tapped(position: Vector2)
signal swiped(direction: Vector2i, start_position: Vector2)
signal hold_started(position: Vector2)
signal released(position: Vector2, duration: float)
func cancel() -> void
```

Add it as a child node (type `Node`, script `one_finger_input.gd`) and connect:

```gdscript
@onready var _input: OGKOneFingerInput = $Input

func _ready() -> void:
	_input.tapped.connect(_on_tap)
	_input.swiped.connect(func(dir: Vector2i, _from: Vector2) -> void: _move(dir))
```

Exports: `tap_on_press` (default `true`: a tap fires on finger-down, which feels faster),
`swipe_min_distance` (64), `tap_max_duration` (0.3), `hold_min_duration` (0.45), `enabled` and
`keyboard_taps` (`ui_accept`, by default Enter or Space, sends a tap at the screen centre). It
tracks only the first finger, and UI controls get their touches first.

## OGKCameraShake2D: screen shake

```gdscript
func add_trauma(amount: float) -> void   # 0..1, strength = trauma²
func stop_shake() -> void
```

Use it instead of `Camera2D`. Turn it off for reduced-motion players:

```gdscript
camera.add_trauma(0.45)
OGK.on_setting(&"reduced_motion", func(on: bool) -> void: camera.shake_enabled = not on)
```

Exports: `shake_enabled`, `max_offset`, `max_roll`, `decay` (trauma lost per second). It processes only
while shaking.

## OGKSettingsPanel: a generated settings screen

```gdscript
signal closed
func setup(settings: OGKSettings, title: String = "SETTINGS_TITLE") -> void
```

```gdscript
var panel := OGKSettingsPanel.new()
panel.setup(OGK.settings)                       # call before adding to the tree
panel.closed.connect(func() -> void:
	OGK.flush()
	panel.queue_free())
add_child(panel)
```

Booleans become toggles, numbers become sliders and settings with `choices` become drop-downs.
Settings marked `hidden` are skipped. Labels are translation keys. Give it a theme from
`OGKThemeFactory.build()` for touch-sized controls (88 px minimum).

## OGKSafeAreaContainer: stay clear of notches

```gdscript
var safe := OGKSafeAreaContainer.new()          # fills its parent
root.add_child(safe)
safe.add_child(my_hud_column)
```

It applies `OGKPlatform.safe_area_insets()` plus `padding` (24 px) and updates when the viewport
size changes. Insets are zero on desktop and web. The HUD and overlays in FOLDBACK use it.

## Related helpers

- `OGKUIKit.button(text, on_pressed)`, `label(text, size, color)`, `centered_column(children)`,
  `fade_in(control, duration, reduced_motion)`, `pop(control, ...)`, `focus_first(root)`.
- `OGKThemeFactory.build(palette: Dictionary = {}, font_size: int = 32, corner_radius: int = 18) -> Theme` (static).
- `OGKComboTracker`, `OGKHealth`, `OGKDifficultyCurve`: gameplay helpers used by FOLDBACK's sim.
- `OGKLocale`, `OGKPlatform`, `OGKPerfMonitor`, `OGKDebugOverlay` (F3).

See the [API reference](../api/README.md) for all methods.
