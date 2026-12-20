# FOLDBACK

> Your orb runs up a four-lane paper track. Tap to fold the next panel over its centre crease,
> mirroring spikes, gems and arrows, so your path stays safe.

FOLDBACK is the flagship example for OpenGameKit: a one-finger arcade game with 15 to 90 second
runs, built entirely on the framework. Its visuals are drawn in code and its sounds are generated
by `OGKSfxSynth`, so it ships **no third-party assets**. It has no ads, no purchases, no energy
system and no waiting.

## Play

From the repository root:

```bash
godot --path .                                                          # main menu
godot --path . res://examples/foldback/scenes/game.tscn                 # straight into a run
godot --path . res://examples/foldback/scenes/game.tscn -- --seed=42    # replay seed 42
```

Or open the project in the editor and press F5. The first run imports the project. If you see
"not declared" errors, see [troubleshooting](../../docs/troubleshooting.md).

## Controls

| Input | Action |
|---|---|
| Tap anywhere (touch or left mouse button) | fold the highlighted panel. Tap again to unfold it |
| Enter or Space (`ui_accept`) | same as a tap |
| Pause button (top right, "II") | pause |
| Escape (`ui_cancel`) while paused | resume |
| F3 | show or hide the performance overlay |

Only the first finger counts, so the game is fully playable one-handed. A tap fires when your finger
goes **down**, not when it lifts, which makes the game feel faster. The run also pauses
automatically when the window or app loses focus.

## Rules

The orb moves up the track by itself, one row at a time, and speeds up as you survive. The track is
made of **panels**, each a block of rows with four lanes. The next panel you have not entered yet is
**highlighted** with an outline and a dashed centre crease.

- **Fold:** a tap mirrors the highlighted panel left to right. Lane 0 swaps with lane 3, and lane 1
  with lane 2. Once you enter a panel, it is locked.
- **Spikes** (red triangles) end the run, unless you have a shield.
- **Gems** (gold diamonds) give points and build your combo.
- **Arrows** (blue chevrons) push you one lane sideways on the next row. An arrow pointing into a
  wall does nothing. Folding a panel reverses its arrows.
- **Shields** (green rings) absorb the next spike hit. You can hold one at a time. They start to
  appear once the difficulty reaches 30 %.
- **Path preview:** a dotted line shows where you will go if you do nothing. It turns red with an X
  where that path hits a spike. Tap, and watch the path move out of danger.

Every generated panel is fair: from every entry lane, at least one orientation (folded or not) can
be survived without a shield. Once the difficulty passes 10 %, every panel also contains a real
decision: some lane where only one orientation survives.

## Scoring and combo

From `design/game.json` and `design/mechanics/gems_and_combo.json`:

| Event | Points |
|---|---|
| each row travelled | 1 × multiplier |
| gem | 10 × multiplier |
| perfect panel (you collected all gems you could reach) | 15 × multiplier |
| clutch fold | 25 × multiplier |

- **Multiplier** = 1 + combo ÷ 5 (rounded down), up to **×8**.
- **Combo hits:** each gem, each clutch fold and each perfect panel adds one.
- **Combo breaks** after 6 seconds without a hit, or when you clear a panel where you could have
  collected gems but got none. The bar under the score shows the time left.
- **Clutch:** a fold made within 1.25 rows of entering a panel, when the other orientation would
  have killed you. A "CLUTCH!" popup appears.

**Difficulty** rises over 80 seconds (exponent 0.9). Speed goes from 3 to 8 rows per second, panels
shrink from 6 to 4 rows, spike chance rises from 0.20 to 0.42, and arrow chance from 0.05 to 0.18.

## Achievements

All local, stored in the save file:

| Achievement | Goal |
|---|---|
| First Fold | flip a panel |
| Half Minute | survive 30 seconds in one run |
| Full Minute | survive 60 seconds in one run |
| Nerves of Paper | 10 clutch flips in one run |
| Gem Hoarder | collect 100 gems in total |
| Paper Chain | reach a 20 combo |

## Accessibility and settings

Open **Settings** from the main menu or the pause menu:

| Setting | Effect |
|---|---|
| Master volume, Sound effects | volume sliders |
| Vibration | short haptic pulses on folds, gems, shields, clutch folds and death (phones and web only) |
| Reduce motion | turns off screen shake, makes panel flips and menu/overlay fade-ins instant, makes particle bursts smaller, and stops the score "pop" and the tutorial pulse |
| Show performance overlay | the FPS / frame-time overlay (same as F3) |
| Language | `auto` (follow the device) or a locale code: `en`, `es`, `pt_BR` |
| Show path preview | turns the dotted path line on or off |

Spikes, gems, arrows and shields have different **shapes**, not only different colours. Buttons are
at least 88 px tall in the 720×1280 layout, the menus work with keyboard focus, and the UI respects
phone safe areas. The tutorial screen appears on your first run only.

## Framework systems used

FOLDBACK uses 22 framework systems (listed in `design/game.json` → `systems_used`):

| System | Used for |
|---|---|
| `OGKOneFingerInput` | taps from touch, mouse and keyboard |
| `OGKStateMachine` | run states: ready, playing, paused, dead |
| `OGKEventBus` (`OGK.events`) | fold, gem and run-ended events for achievements |
| `OGKObjectPool` | panel views, particle bursts, score popups |
| `OGKDifficultyCurve` | the 80-second difficulty ramp |
| `OGKHealth` | one life plus one shield slot |
| `OGKComboTracker` | combo, multiplier and 6 s timeout |
| `OGKHighScoreTable` | local top 10 (key `foldback_scores`) |
| `OGKAchievements` | the six achievements |
| `OGKSaveStore`, `OGKSettings` | save file and settings |
| `OGKAudioManager`, `OGKSfxSynth` | nine generated sound effects |
| `OGKSceneManager` | fades between menu and game |
| `OGKCameraShake2D` | screen shake on shield breaks, clutches and death |
| `OGKThemeFactory`, `OGKUIKit` | the UI theme and widgets |
| `OGKSafeAreaContainer` | HUD and overlays clear of notches |
| `OGKSettingsPanel` | the generated settings screen |
| `OGKLocale` | language selection |
| `OGKPlatform` | haptics and safe-area insets |
| `OGKDebugOverlay` | the performance overlay |

## Files

```text
examples/foldback/
├── data/default_tuning.tres      # every gameplay number (FoldbackTuning)
├── design/
│   ├── game.json                 # game spec
│   └── mechanics/                # fold, shift_arrows, gems_and_combo, shield, procedural_panels
├── i18n/strings.csv              # en, es, pt_BR (Godot imports it as .translation files)
├── scenes/
│   ├── menu.tscn                 # main scene: menu over an attract-mode demo
│   ├── game.tscn                 # a run: World, Input, Hud, Tutorial, Pause, Results
│   └── world.tscn                # Track, Panels, PathPreview, Player, Fx, Camera
└── scripts/
    ├── game.gd                   # controller: state machine, input, scores, persistence
    ├── menu.gd                   # menu + autopilot background
    ├── foldback_setup.gd         # registers sounds, achievements, settings, theme (idempotent)
    ├── achievement_tracker.gd    # OGK.events → achievement progress
    ├── sim/                      # pure rules: FoldbackSim, FoldbackPanel, FoldbackPanelGenerator,
    │                             #   FoldbackAutopilot, FoldbackTuning
    ├── view/                     # FoldbackWorld, panel/player/track views, path preview, FX, layout
    └── ui/                       # HUD, overlay base, tutorial, pause, results
```

Tests are in `tests/godot/foldback/`. Rules, views and UI are kept apart on purpose:
[docs/architecture.md](../../docs/architecture.md) explains why.

## Replaying a run

Each run uses a seed, which the results screen shows ("seed 1234"). The rules are deterministic, so
the same seed with the same taps at the same moments gives the same run. To replay a seed:

```bash
godot --path . res://examples/foldback/scenes/game.tscn -- --seed=42
```

While `--seed` is set, **Retry** reuses the same seed every time, which is useful for reproducing a
bug. High-score entries also store the seed and the run time.

## Tuning

All balance numbers live in `data/default_tuning.tres`, a `FoldbackTuning` resource. To change them,
open it in the Godot inspector or edit the text file:

| Group | Fields |
|---|---|
| Difficulty | `difficulty` (an `OGKDifficultyCurve`: `ramp_seconds` 80, `exponent` 0.9, `start_level` 0) |
| Pace | `speed_easy` 3, `speed_hard` 8, `lead_in_rows` 3 |
| Generation | `rows_easy` 6, `rows_hard` 4, `hazard_easy` 0.2, `hazard_hard` 0.42, `shift_easy` 0.05, `shift_hard` 0.18, `gem_chance` 0.14, `shield_chance` 0.012, `shield_min_level` 0.3, `decision_min_level` 0.1, `generator_attempts` 64 |
| Scoring | `clutch_rows` 1.25, `points_row` 1, `points_gem` 10, `points_clutch` 25, `points_perfect` 15, `combo_step` 5, `combo_max_multiplier` 8, `combo_timeout` 6 |

"easy" values apply at difficulty 0 and "hard" values at difficulty 1. After changing them, run:

```bash
python3 scripts/ogk.py test --filter foldback
```

The playthrough tests act as a balancing harness. Across eight seeds, they check that a player who
folds correctly survives 90 seconds, that a player who never folds dies (on average within 2 to 30
seconds), that late folds register as clutches, and that maximum difficulty is reached within 90
seconds. If you rename or remove a field, update the mechanic specs too: `ogk validate` rule SPEC004
checks that each `FoldbackTuning.<field>` named in a spec exists.

If you change rules rather than numbers, update the spec in `design/mechanics/` first. See
[docs/tutorials/new-mechanic.md](../../docs/tutorials/new-mechanic.md).
