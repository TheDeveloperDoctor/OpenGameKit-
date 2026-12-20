---
name: ogk-godot-scenes
description: Create or change Godot .tscn scenes and their thin controller scripts in OpenGameKit, including node layout, CanvasLayer ordering, pause behaviour, pooling and scene-level tests. Use when adding a scene, editing game.tscn/menu.tscn/world.tscn, or wiring nodes to framework services; not for pure rules code.
---

# OGK Godot scenes

## When to use
- New screen or scene (`ogk scaffold scene`), or edits to `examples/foldback/scenes/*.tscn`.
- Wiring a scene to `OGK` services, a `FoldbackSim`, or framework nodes such as `OGKOneFingerInput`.
- A scene must keep working while the tree is paused, or must be testable headlessly.

## Workflow
1. `ogk context` lists every scene and its top-level nodes. Read the target `.tscn` and its script.
2. New scene: `python3 scripts/ogk.py scaffold scene <snake_name> --root Control` (roots: Node, Node2D, Node3D, Control, CanvasLayer; default Node2D). It writes `examples/<game>/scenes/<name>.tscn` and `examples/<game>/scripts/<name>.gd`.
3. Keep the script thin: fetch children with typed `@onready`, connect signals in `_ready`, and delegate rules to a `RefCounted` class.
4. Call `FoldbackSetup.ensure()` (idempotent) at the top of `_ready` in any FOLDBACK scene so it also runs standalone from the editor (F6).
5. Add or extend a scene test in `tests/godot/<game>/` (pattern below).

## Implementation standards
- Hand-edit `.tscn` files only for simple structure (nodes, `ext_resource`, script). Every `res://` path must exist or `ogk validate` raises ARCH002.
- Typed node references: `@onready var _hud: FoldbackHud = $Hud`. The child's script must declare that `class_name`.
- Composition over inheritance: `game.tscn` instances `world.tscn` and attaches framework scripts directly to plain nodes (`Input` node uses `one_finger_input.gd`).
- Building UI in code is the house style (`FoldbackHud._ready`, `FoldbackOverlay._build`). It keeps `.tscn` files small and translation keys in one place.
- CanvasLayer order in use: HUD `layer = 10`, overlays `layer = 20`, `OGKSceneManager.LAYER` 100, `OGKDebugOverlay.LAYER` 120. Fit new layers into this order.
- Anything that must work while `get_tree().paused` is true sets `process_mode = Node.PROCESS_MODE_ALWAYS` (overlays, the `OGK` autoload).
- No mid-run `instantiate()`/`queue_free()` for frequently spawned nodes: use `OGKObjectPool` (see `FoldbackWorld._panel_pool`, `FoldbackFxLayer`).
- Change scenes with `OGK.scenes.change_scene(path)`. Restart in place (reset the sim and visuals) instead of reloading when possible (`game.gd` `restart()`).
- Disconnect from long-lived emitters (`OGK.events`, `OGK.achievements`) in `_exit_tree`, as `game.gd` does.

## Validation
```bash
python3 scripts/ogk.py validate            # ARCH002 missing res:// in .tscn/.gd, PROJ001 main scene
python3 scripts/ogk.py test --filter test_game_scene
python3 scripts/ogk.py test
godot --path . res://examples/foldback/scenes/game.tscn   # manual look; needs a display
```

## Examples
`examples/foldback/scenes/game.tscn` is a root `Node` with `World` (instanced `world.tscn`), `Input`, `Hud`, `Tutorial`, `Pause` and `Results`. Its controller only wires things together (`scripts/game.gd`):
```gdscript
@onready var _world: FoldbackWorld = $World
@onready var _input: OGKOneFingerInput = $Input

func _ready() -> void:
	FoldbackSetup.ensure()
	sim = FoldbackSim.new(tuning, _next_seed())
	_world.bind(sim)
	_input.tapped.connect(_on_tap)
```
Run flow is an `OGKStateMachine` with declared transitions, so an illegal jump warns instead of corrupting state:
```gdscript
fsm.add_state(&"playing", _on_play, _tick_playing)
fsm.allow(&"ready", &"playing").allow(&"playing", &"paused").allow(&"paused", &"playing")
```
Scene test pattern (`tests/godot/foldback/test_game_scene.gd`): instance, wait one frame, disable processing, then step manually with a fixed delta.
```gdscript
func before_each() -> void:
	_game = (load(GAME_SCENE) as PackedScene).instantiate()
	add_child(_game)
	await wait_frames(1)
	_game.set_process(false)
```

## Completion criteria
- [ ] Scene runs standalone (F6) and from the menu; script stays thin, with no rule logic.
- [ ] All `res://` references resolve: `ogk validate` reports 0 errors.
- [ ] Pause-safe nodes use `PROCESS_MODE_ALWAYS`; frequently spawned nodes are pooled.
- [ ] A scene test drives it with `_process(DT)` and passes in `ogk test`.
