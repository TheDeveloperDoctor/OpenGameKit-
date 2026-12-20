---
name: ogk-game-architecture
description: Decide where code belongs in OpenGameKit (framework addon vs game, pure RefCounted rules vs presentation nodes, OGK autoload services, event bus) and keep ARCH001 layering intact. Use when adding a new system, moving code between addons/opengamekit and examples/, or reviewing a structural change; not for edits inside a single existing function.
---

# OGK game architecture

## When to use
- A feature needs a new class, service, autoload entry or folder.
- Code might move between `addons/opengamekit/` (framework) and `examples/<game>/` (game).
- A review asks "is this in the right layer?" or `ogk validate` reports ARCH001/ARCH002/ARCH003.

`ogk` below means `python3 scripts/ogk.py` (or the installed `ogk`). Run from the repo root.

## Workflow
1. Run `ogk context` and read `.ogk/context.md` (class map, scenes, tests, last test result).
2. Place the code using the layer table. If two layers fit, pick the lower (more reusable, more testable) one only when a second game would plausibly use it (YAGNI).
3. Wire dependencies downward only. Framework code learns about game code through a signal, `OGK.events`, a `Callable` or a `Resource`, never through a `res://examples/...` path or a `Foldback*` class name.
4. Write or update the mechanic spec first for gameplay changes (see `$ogk-mechanic-design`).
5. Validate, test, then update `CHANGELOG.md` (*Unreleased*) and docs.

| Layer | Location | Allowed to know about | Example |
|---|---|---|---|
| Framework system | `addons/opengamekit/<area>/` | other framework classes only | `OGKComboTracker`, `OGKObjectPool` |
| Service hub | `addons/opengamekit/core/ogk.gd` (autoload `OGK`) | framework classes | `OGK.events`, `OGK.save`, `OGK.settings`, `OGK.audio`, `OGK.scenes`, `OGK.achievements` |
| Game rules | `examples/foldback/scripts/sim/` | framework logic classes, tuning resource | `FoldbackSim`, `FoldbackPanelGenerator` |
| Presentation | `examples/foldback/scripts/view/`, `scripts/ui/` | rules (read-only, via signals) | `FoldbackWorld`, `FoldbackHud` |
| Controller | `examples/foldback/scripts/game.gd`, `menu.gd` | everything above; owns the run FSM | `game.gd` |
| Data | `examples/foldback/data/*.tres`, `design/*.json` | n/a | `default_tuning.tres`, `game.json` |

## Implementation standards
- Rules classes extend `RefCounted` and touch no nodes, input, audio or `OGK`. That is what lets `FoldbackAutopilot`, headless tests and the benchmark drive the same code.
- One source of truth per rule. `FoldbackPanel.simulate()` and `step_lane()` are used by both the generator's fairness check and the live sim, so they cannot disagree.
- Randomness: a seeded `RandomNumberGenerator` owned by the system (`FoldbackSim._rng`, injected into `FoldbackPanelGenerator`). No global `randf()` in rules.
- Numbers live in a `Resource` (`FoldbackTuning`), not in code. Spec parameters point at them (`source: "FoldbackTuning.clutch_rows"`, checked by SPEC004).
- Cross-cutting reactions (achievements, analytics-like counters) subscribe to `OGK.events`; gameplay code just emits.
- New `OGK` services: add only when at least two scenes need shared state. Otherwise pass the object in.
- A suppression such as `# ogk-ignore: ARCH001 (reason)` needs a real reason. The only existing one is the default test dir in `addons/opengamekit/testing/test_runner.gd`.

## Validation
```bash
python3 scripts/ogk.py validate            # ARCH001 layering, ARCH002 missing res://, ARCH003 duplicate class_name
python3 scripts/ogk.py validate --godot    # also compiles every script (GODOT001)
python3 scripts/ogk.py test
python3 scripts/ogk.py docs --check        # if public framework doc comments changed (run `ogk docs` to regenerate)
```

## Examples
Rules with no presentation (`examples/foldback/scripts/sim/foldback_sim.gd`):
```gdscript
class_name FoldbackSim
extends RefCounted
## Complete FOLDBACK game rules with no rendering, input or audio.
signal panel_folded(panel: FoldbackPanel)
```
Presentation binds to rules by signals and owns no rules (`scripts/view/foldback_world.gd`):
```gdscript
func bind(target: FoldbackSim) -> void:
	sim = target
	sim.panel_added.connect(_on_panel_added)
	sim.panel_folded.connect(_on_panel_folded)
```
Dependency inversion through the event bus (`scripts/game.gd` emits, `scripts/achievement_tracker.gd` subscribes):
```gdscript
sim.panel_folded.connect(func(_p: FoldbackPanel) -> void: OGK.events.emit(FoldbackAchievementTracker.EVENT_FOLD))
# FoldbackAchievementTracker._init:
bus.subscribe(EVENT_FOLD, _on_fold)
```
The same sim drives three consumers: `game.gd` (player input), `menu.gd` (attract mode with `FoldbackAutopilot`) and `benchmarks/foldback_benchmark.gd`.

## Completion criteria
- [ ] Every new class sits in the layer the table assigns; no framework file names game paths or classes.
- [ ] Rules are in `RefCounted` classes with seeded RNG and tuning in a resource.
- [ ] Presentation reacts to signals and does not mutate rule state except through public rule methods (`fold()`, `reset()`).
- [ ] `ogk validate` shows 0 errors and `ogk test` passes; real summary lines quoted in the report.
- [ ] Spec, docs and `CHANGELOG.md` updated where behaviour changed.
