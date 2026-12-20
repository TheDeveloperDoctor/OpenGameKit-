# Tutorial: your first game

In this tutorial you create a new project with `ogk init`, read the starter game, change one rule
with a test first, and play the result. It takes about 15 minutes.

You need the setup from the [quickstart](../quickstart.md): Godot 4.4+ and Python 3.10+. The examples
assume the OpenGameKit checkout is at `~/OpenGameKit`, and they use `ogk` as short for
`python3 ~/OpenGameKit/scripts/ogk.py`. If you ran `pipx install -e tools/ogk_cli`, plain `ogk` works.

## 1. Create the project

```bash
cd ~
ogk init my_game
cd my_game
```

```text
created /home/you/my_game
next:
  cd /home/you/my_game
  ogk test        # imports the project and runs the starter tests
  godot --path .  # play
```

The id defaults to the folder name (`my_game`), which must be snake_case. Use `--title "My Game"`
for a different display name.

What you get:

```text
my_game/
├── AGENTS.md               # rules for AI coding agents working in this project
├── README.md
├── ogk.json                # manifest: game id, spec path, test folders, validate roots
├── project.godot           # 720×1280 portrait, GL Compatibility, OGK autoload, plugin enabled
├── .gitignore
├── addons/opengamekit/     # a full copy of the framework
├── .agents/skills/         # repository skills (unless --no-skills)
├── game/
│   ├── main.tscn           # Main (Node2D) with Input (OGKOneFingerInput) and Hud/Label
│   ├── main.gd             # the scene script: input, timer, drawing, audio
│   ├── rules.gd            # MyGameRules: pure scoring rules
│   └── design/game.json    # the game spec
└── tests/godot/test_rules.gd
```

## 2. Run the tests and play

```bash
ogk test
```

```text
godot: 3/3 passed, 0 failed, 0 pending, 0 errors, 0 runtime script errors (6 ms)
PASS — report: /home/you/my_game/.ogk/reports/test.json
```

The first run also imports the project. Now play:

```bash
godot --path .
```

A blue target appears. Tap or click it before you miss. Hits build a combo multiplier (+1 every 5
hits, up to x5), misses break it, and a combo also breaks after 2 seconds without a hit. A run lasts
30 seconds and ends with your score and best score. Tap again to restart.

## 3. Read the code

### `game/rules.gd`: the rules

```gdscript
class_name MyGameRules
extends RefCounted
## Scoring rules for the starter game, kept free of nodes so tests can run them headlessly.

const BASE_POINTS := 10
const HIT_RADIUS := 90.0
const RUN_SECONDS := 30.0


static func is_hit(tap: Vector2, target: Vector2, radius: float = HIT_RADIUS) -> bool:
	return tap.distance_to(target) <= radius


## Closer taps score more: full points at the centre, half at the edge.
static func points_for(tap: Vector2, target: Vector2, multiplier: int, radius: float = HIT_RADIUS) -> int:
	var accuracy := 1.0 - clampf(tap.distance_to(target) / radius, 0.0, 1.0) * 0.5
	return roundi(BASE_POINTS * accuracy) * multiplier
```

This class has no nodes, no input and no audio. That is why it can be tested in milliseconds.
Keep your game's decisions in classes like this. The class name comes from the id: `my_game` becomes
`MyGameRules`.

### `game/main.gd`: the scene

`main.gd` wires the rules to framework systems:

- `OGKOneFingerInput` (the `Input` node) emits `tapped(position)` from touch, mouse or Enter/Space.
- `OGKComboTracker.new(5, 5, 2.0)`: +1 multiplier every 5 hits, a cap of 5, and a 2 s timeout.
- `OGKHighScoreTable.new(OGK.save, "my_game_scores", 10)`: a local top-10 list, stored in the save.
- `OGK.audio.register(&"hit", OGKSfxSynth.generate({...}))`: sounds are generated in code, with no
  audio files.
- `OGK.haptic(30)` on a miss (only on phones, and only if the player allows vibration).
- `OGK.flush()` at the end of a run writes the save file.

The important part is `_on_tap`:

```gdscript
func _on_tap(position: Vector2) -> void:
	if not _running:
		get_tree().reload_current_scene()
		return
	if MyGameRules.is_hit(position, _target):
		_combo.hit()
		_score += MyGameRules.points_for(position, _target, _combo.multiplier())
		OGK.audio.play(&"hit", 0.05)
		_move_target()
	else:
		_combo.break_combo()
		OGK.audio.play(&"miss")
		OGK.haptic(30)
```

The scene decides *when* things happen. `MyGameRules` decides *what they are worth*.

### `tests/godot/test_rules.gd`: the tests

```gdscript
extends OGKTestCase


func test_tap_inside_radius_hits() -> void:
	assert_true(MyGameRules.is_hit(Vector2(10, 0), Vector2.ZERO))
	assert_false(MyGameRules.is_hit(Vector2(500, 0), Vector2.ZERO))


func test_centre_hits_score_full_points_times_multiplier() -> void:
	assert_eq(MyGameRules.points_for(Vector2.ZERO, Vector2.ZERO, 3), MyGameRules.BASE_POINTS * 3)


func test_edge_hits_score_half() -> void:
	var edge := Vector2(MyGameRules.HIT_RADIUS, 0)
	assert_eq(MyGameRules.points_for(edge, Vector2.ZERO, 1), roundi(MyGameRules.BASE_POINTS * 0.5))
```

## 4. Change a rule, test first

New rule: **a perfect hit (within 15 px of the centre) scores double.**

First write the test. Add it to `tests/godot/test_rules.gd`:

```gdscript
func test_perfect_hit_scores_double() -> void:
	# 10 px from the centre is ~94% accurate: 9 points, doubled to 18.
	assert_eq(MyGameRules.points_for(Vector2(10, 0), Vector2.ZERO, 1), 18)
```

Run it and watch it fail:

```bash
ogk test --filter perfect
```

```text
[FAILED] res://tests/godot/test_rules.gd::test_perfect_hit_scores_double
    - expected 18, got 9 (line 20)
godot: 0/1 passed, 1 failed, 0 pending, 0 errors, 0 runtime script errors (5 ms)
FAIL — report: /home/you/my_game/.ogk/reports/test.json
```

The exit code is 1. A test that fails before the change proves it can catch the problem.

Now change `game/rules.gd`:

```gdscript
const PERFECT_RADIUS := 15.0
const PERFECT_BONUS := 2


## Closer taps score more: full points at the centre, half at the edge.
## Taps within PERFECT_RADIUS score PERFECT_BONUS times as much.
static func points_for(tap: Vector2, target: Vector2, multiplier: int, radius: float = HIT_RADIUS) -> int:
	var distance := tap.distance_to(target)
	var accuracy := 1.0 - clampf(distance / radius, 0.0, 1.0) * 0.5
	var bonus := PERFECT_BONUS if distance <= PERFECT_RADIUS else 1
	return roundi(BASE_POINTS * accuracy) * multiplier * bonus
```

Run everything:

```bash
ogk test
ogk validate
```

Read the results carefully. Your new test passes, but the existing test
`test_centre_hits_score_full_points_times_multiplier` now **fails** (`expected 30, got 60`), because
a centre hit is also a perfect hit. That is the test suite doing its job:
your rule changed the meaning of an old rule. Decide which one is right. Here, update the old test
to expect `MyGameRules.BASE_POINTS * MyGameRules.PERFECT_BONUS * 3`, then run `ogk test` again until
it prints `PASS`. `ogk validate` should report `0 errors`.

Then record the change in the design spec, `game/design/game.json`. For example, add a sentence to
`core_loop` or `acceptance`. `ogk validate` checks the spec against its schema
([design-specs.md](../design-specs.md)).

## 5. Play it

```bash
godot --path .
```

Aim for the white centre of the target.

## Where to go next

- Add a real mechanic with its own spec: [new-mechanic.md](new-mechanic.md).
- Use more framework systems (settings screen, achievements, scene changes):
  [using-framework-systems.md](using-framework-systems.md).
- Read how FOLDBACK is built for a larger example: [architecture.md](../architecture.md).
- Export it: [platforms.md](../platforms.md). A new project has no `export_presets.cfg`. Create the
  presets in the editor under **Project → Export**, and `ogk build` will find them.
