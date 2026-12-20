# OGKSceneManager

*extends Node* · source: [`addons/opengamekit/scenes/scene_manager.gd`](../../addons/opengamekit/scenes/scene_manager.gd)

Scene changes with a fade transition and a loading indicator.

Uses threaded loading where the platform supports it so large scenes don't
freeze the fade. The "loading" label appears only if loading takes longer
than `loading_label_delay` — no fake loading screens.
```gdscript
OGK.scenes.change_scene("res://game/game.tscn")
await OGK.scenes.fade(func() -> void: _reset_level())  # in-scene transition
```

## Signals

- `scene_changed(path: String)`

## Exported properties

- `fade_duration: float`
- `loading_label_delay: float`
- `fade_color: Color`

## Methods

### `func is_busy() -> bool`

### `func change_scene(path: String) -> void`

Fades out, loads `path`, swaps scenes, fades in.

### `func fade(between: Callable, duration_scale: float = 1.0) -> void`

Fades out, runs `between` (e.g. reset a level), fades back in.
