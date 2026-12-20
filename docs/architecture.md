# Architecture

This page explains how OpenGameKit is put together and why. FOLDBACK is the worked example
throughout.

## Layers

```mermaid
flowchart TB
    subgraph Framework["Framework: addons/opengamekit (no game knowledge)"]
        direction LR
        Pure["Pure systems (RefCounted)<br/>OGKEventBus, OGKStateMachine, OGKObjectPool,<br/>OGKSaveStore, OGKSettings, OGKHighScoreTable,<br/>OGKAchievements, OGKComboTracker, OGKHealth,<br/>OGKDifficultyCurve, OGKSfxSynth, OGKPerfMonitor"]
        Nodes["Node systems<br/>OGKOneFingerInput, OGKAudioManager,<br/>OGKSceneManager, OGKCameraShake2D,<br/>OGKSafeAreaContainer, OGKSettingsPanel"]
    end
    subgraph Rules["Game rules: pure RefCounted, no nodes, input or audio"]
        Sim["FoldbackSim, FoldbackPanel,<br/>FoldbackPanelGenerator, FoldbackAutopilot,<br/>FoldbackTuning (Resource)"]
    end
    subgraph Presentation["Views and controller (nodes)"]
        Ctrl["game.gd, menu.gd (controllers)"]
        Views["FoldbackWorld, FoldbackPanelView,<br/>FoldbackHud, overlays"]
    end
    Services["OGK autoload (core/ogk.gd)<br/>events, save, settings, achievements,<br/>audio, scenes, debug_overlay"]

    Rules -->|uses| Pure
    Ctrl -->|owns and drives| Rules
    Ctrl --> Views
    Views -->|reads state, listens to signals| Rules
    Ctrl -->|uses| Services
    Views -->|uses| Services
    Services -->|instances| Framework
```

From bottom to top:

1. **Framework** (`addons/opengamekit`). Reusable systems. Most are plain `RefCounted` classes you
   can create with `.new()`, and that is how the tests use them. A few are nodes because they need
   the scene tree (input, audio, scene changes, camera, UI).
2. **Game rules** (`examples/foldback/scripts/sim/`). Everything that decides what happens:
   movement, collisions, scoring, generation. These classes are `RefCounted`. They never touch
   nodes, input or audio.
3. **Views and controller** (`examples/foldback/scripts/game.gd`, `view/`, `ui/`). The controller
   (`game.gd`) owns the run's state machine and forwards taps to the sim. Views draw the sim's state
   and react to its signals. They own no rules.
4. **The `OGK` autoload** (`addons/opengamekit/core/ogk.gd`). One shared instance of each common
   service: `OGK.events`, `OGK.save`, `OGK.settings`, `OGK.achievements`, `OGK.audio`, `OGK.scenes`
   and `OGK.debug_overlay`. It also applies the core settings (volumes, FPS overlay, language), and
   it writes the save when the app pauses or closes.

## FOLDBACK runtime data flow

```mermaid
sequenceDiagram
    participant In as OGKOneFingerInput
    participant G as game.gd (controller)
    participant S as FoldbackSim
    participant W as FoldbackWorld / FoldbackHud
    participant E as OGK.events
    participant A as FoldbackAchievementTracker

    In->>G: tapped(position)
    G->>S: fold()
    S-->>W: panel_folded(panel)
    W->>W: flip panel view, burst, sound, haptic
    G->>E: emit("foldback.fold")
    E->>A: _on_fold → OGK.achievements.add_progress("first_fold")
    loop every frame while playing
        G->>S: update(min(delta, 0.05))
        S-->>W: stepped, shifted, gem_collected, panel_entered, panel_cleared
        S-->>W: score_changed(score, multiplier) → FoldbackHud.set_score
        G->>W: sync() (move player and camera)
    end
    S-->>G: died(row, lane)
    G->>E: emit("foldback.run_ended", stats)
    E->>A: report_max(survivor_30, clutch_10, combo_20, ...)
    G->>G: submit high score, OGK.flush()
```

Points to notice:

- The sim **never calls** the view, the HUD or audio. It only emits signals. `FoldbackWorld.bind(sim)`
  connects the view to them.
- Achievements are **decoupled** through `OGK.events`. Gameplay code emits `foldback.fold`,
  `foldback.gem` and `foldback.run_ended`, and only `FoldbackAchievementTracker` knows which
  achievements they feed.
- The controller clamps each frame's delta to 0.05 s (`MAX_FRAME_DELTA`), so a hitch cannot skip
  rows without the player seeing them.
- The menu reuses the same pieces. `menu.gd` runs a `FoldbackSim` driven by `FoldbackAutopilot`
  behind the buttons (attract mode), with sounds turned off (`feedback_enabled = false`).

## CLI pipeline

```mermaid
flowchart LR
    init["ogk init<br/>new project"] --> scaffold["ogk scaffold<br/>mechanic / scene"]
    scaffold --> context["ogk context<br/>.ogk/context.md/.json"]
    context --> validate["ogk validate<br/>static checks (Python)"]
    validate -->|--godot| compile["Godot script check<br/>GODOT001"]
    validate --> test["ogk test<br/>headless OGKTestCase<br/>.ogk/reports/test.json"]
    test --> bench["ogk benchmark<br/>.ogk/reports/benchmark.json"]
    bench --> build["ogk build Preset<br/>build/..."]
    test --> docs["ogk docs<br/>docs/api/*.md"]
    context -.-> ai["ogk ai (optional)<br/>ask / diagnose / codex"]
    test -.->|report JSON| ai
```

`ogk context`, `ogk validate`, `ogk docs` and `ogk scaffold` are pure Python and do not start Godot.
`ogk test`, `ogk benchmark`, `ogk build` and `ogk validate --godot` run Godot headless with
`--headless --path <project>`. Before they do, they run Godot's import step if the class cache is
missing or older than any script, scene or asset. See [cli.md](cli.md).

## Design rules

### The framework never references game code (ARCH001)

Nothing in `addons/opengamekit` may mention a `res://` path outside the addon, or use a
`class_name` declared outside it. `ogk validate` enforces this as rule
[ARCH001](validation-rules.md#arch001-framework-depends-on-game-code). When framework code needs
something from the game, the dependency is turned around:

- **signals:** `OGKAchievements.unlocked`, `OGKSettings.changed`
- **events:** `OGK.events.emit(&"foldback.gem")`
- **callables:** the `OGKObjectPool` factory, `OGKStateMachine` state callbacks,
  `OGK.on_setting(key, applier)`
- **resources and data:** `OGKSettings` metadata drives `OGKSettingsPanel`

This is what lets `ogk init` copy the addon unchanged into a new project.

### Rules are pure and deterministic

`FoldbackSim` owns a single `RandomNumberGenerator`, seeded in `reset(run_seed)` and shared with
`FoldbackPanelGenerator`. Rules code never calls the global `randf()`. Given the same seed and the
same sequence of `update(delta)` and `fold()` calls, a run is identical every time. A test checks
this (`test_same_seed_and_inputs_replay_identically`). This gives you:

- **headless gameplay tests:** whole runs in milliseconds, no window
  ([testing.md](testing.md#headless-gameplay-tests-with-the-autopilot))
- **replays and bug reports:** `godot --path . res://examples/foldback/scenes/game.tscn -- --seed=42`
  (the results screen shows the seed of each run)
- **an autopilot** (`FoldbackAutopilot`) that plays through the public API, used for tests, the
  benchmark and the menu background

Only the controller chooses a random seed (`randi()` in `game.gd`), and only when you have not
passed `--seed`.

### No instancing mid-run: pooling

Creating and freeing nodes during play causes frame hitches on low-end phones. `OGKObjectPool`
creates nodes once and then switches them on and off (`visible` and `process_mode`). FOLDBACK pools:

| What | Where | Pre-created / maximum |
|---|---|---|
| panel views | `FoldbackWorld` | 6 / 24 |
| particle bursts | `FoldbackFxLayer` | 6 / 16 |
| score popups | `FoldbackFxLayer` | 4 / 12 |

Pooled nodes can define `on_pool_acquire()` and `on_pool_release()` to reset themselves
(`FoldbackPanelView.on_pool_release()` kills its tween). In the recorded benchmark, the game scene
never went above 91 nodes ([benchmarks.md](benchmarks.md)).

Other per-frame savings: panels redraw only when they change (`queue_redraw()`), the path preview
updates on sim events rather than every frame, the track grid is drawn once and snapped along with
the camera, and `OGKCameraShake2D` and `OGKOneFingerInput` only process while they are active.

### Saves: versioned JSON with atomic writes

`OGKSaveStore` keeps all persistent data (settings, high scores, achievements, tutorial flag) in one
JSON file, `user://ogk_save.json` by default.

- **Atomic writes.** `save_data()` writes to `<path>.tmp`, then renames it over the real file. A
  crash or power loss during the write cannot leave a half-written save.
- **Corruption handling.** If the file is not valid JSON, it is moved to `<path>.corrupt` and
  `load_data()` returns `ERR_FILE_CORRUPT`. The game then starts fresh instead of crashing.
- **Versions and migrations.** The file stores `_ogk_version`. Register
  `add_migration(from_version, callable)` to upgrade old saves step by step.
- **Why JSON:** save files can be edited by users. Godot's `str_to_var` can construct objects, and
  JSON cannot, so JSON is the safer choice. JSON has no integer type, so read numbers with
  `get_int()` and `get_float()`.
- **When it writes:** systems change the in-memory data, and `OGK.flush()` writes it to disk. FOLDBACK
  flushes at the end of a run, when closing settings, and when going to the menu. The autoload also
  flushes on `NOTIFICATION_WM_CLOSE_REQUEST` and `NOTIFICATION_APPLICATION_PAUSED`.
- **Test isolation:** the `--ogk-save-path=` user argument changes the path. `ogk test` and
  `ogk benchmark` pass `--ogk-save-path=user://ogk_test_save.json`, so tests never touch a player's
  save.

### Why the fold uses `scale.x = -1`

Folding a panel mirrors it across the track centre. In the rules, lane `i` becomes lane `3 - i`, and
left and right arrows swap (`FoldbackPanel.oriented_cell`). The view does **not** redraw the panel
in mirrored form. `FoldbackPanelView` always draws the base layout and sets `scale.x` to `-1` when
folded. The world origin is the fold axis (`FoldbackLayout`), so a negative x-scale mirrors lane
positions and arrow shapes in exactly the same way as the logical mirror. The screen can never
disagree with the rules. The flip also becomes a cheap tween (a "paper flip" of 0.14 s), and it
is instant when Reduce motion is on.

### Tuning lives in resources

Every gameplay number is in `FoldbackTuning` (`examples/foldback/data/default_tuning.tres`).
Mechanic specs point each parameter at the field it comes from (for example
`FoldbackTuning.combo_timeout`), and `ogk validate` checks that the field exists (rule SPEC004). See
[design-specs.md](design-specs.md).

## Where things are

| Need | File |
|---|---|
| Service hub | `addons/opengamekit/core/ogk.gd` |
| FOLDBACK rules | `examples/foldback/scripts/sim/foldback_sim.gd` |
| Panel mirror and movement rules | `examples/foldback/scripts/sim/foldback_panel.gd` |
| Fair panel generation | `examples/foldback/scripts/sim/foldback_panel_generator.gd` |
| Controller (state machine, input, persistence) | `examples/foldback/scripts/game.gd` |
| Presentation | `examples/foldback/scripts/view/foldback_world.gd` |
| One-time content registration | `examples/foldback/scripts/foldback_setup.gd` |

The repository layout itself is explained in
[ADR 0001](decisions/0001-single-godot-project.md).
