# OpenGameKit

**An open-source, AI-native game framework for Godot 4. It is built for solo developers and small
studios who want to ship good mobile games without expensive tools.**

OpenGameKit has three parts:

1. **A reusable Godot 4 addon** (`addons/opengamekit`). It provides typed, testable systems for
   one-finger input, state machines, events, object pooling, saving, settings, audio
   (including procedural sound effects), scene transitions, achievements, high scores,
   difficulty curves, camera shake, accessible UI and a performance overlay.
2. **An AI-native toolchain**. `ogk` is a zero-dependency Python CLI that maps your project for
   coding agents, validates architecture and typing, runs headless gameplay tests, benchmarks,
   exports and scaffolds new code. Fifteen Codex skills and an `AGENTS.md` go with it.
   **No API key is required.** The optional OpenAI layer has budgets, cost estimates and usage tracking.
3. **FOLDBACK**, a complete one-finger arcade game built on the framework.

![FOLDBACK gameplay: four-lane track, highlighted foldable panel, path preview](docs/images/foldback-gameplay.png)

## FOLDBACK in 10 seconds

Your orb runs up a four-lane paper track. **Tap to fold the next panel** over its centre
crease. Folding mirrors everything on the panel, so spikes, gems and arrows all swap sides.
A dotted line shows where you're heading and turns red when you're about to hit a spike.
Avoid red, grab gold, and chain late "clutch" folds for combo multipliers. Runs last
15–90 seconds, and restart takes one tap. There are no ads, no energy meters and no waiting.

## Quick start

You need [Godot 4.4+](https://godotengine.org/download) (developed and tested on **4.7.2**) and Python 3.10+.

```bash
git clone https://github.com/TheDeveloperDoctor/OpenGameKit-.git OpenGameKit
cd OpenGameKit
python3 scripts/ogk.py doctor     # checks your toolchain and explains any fixes
python3 scripts/ogk.py test       # imports the project, runs 120 headless tests
godot --path .                    # play FOLDBACK
```

To start your own game:

```bash
python3 scripts/ogk.py init ../my_game --title "My Game"
cd ../my_game && python3 ../OpenGameKit/scripts/ogk.py test && godot --path .
```

Optional: `pipx install -e tools/ogk_cli` gives you a global `ogk` command.
See [docs/quickstart.md](docs/quickstart.md) for the full walkthrough.

## The `ogk` CLI

| Command | What it does |
|---|---|
| `ogk doctor` | Checks Godot, export templates, Python and optional tools |
| `ogk init <dir>` | Creates a new project with the addon, a playable starter game, tests, a design spec and skills |
| `ogk context` | Writes `.ogk/context.md/.json`, a current map of classes, scenes, specs and tests for AI agents |
| `ogk validate` | Runs typing, architecture-layering, scene-reference and design-spec checks with stable rule IDs (`--godot` compiles every script) |
| `ogk test` | Runs headless GDScript tests (and pytest with `--suite all`) and writes a JSON report |
| `ogk benchmark` | Measures CPU frame-time percentiles plus micro-benchmarks, and compares against a baseline |
| `ogk build <preset>` | Exports with preflight checks (Web and Linux verified) |
| `ogk scaffold mechanic\|scene` | Generates a spec, a pure-logic class and a test, and registers the spec in the game spec |
| `ogk docs` | Generates the API reference from doc comments (`--check` for CI) |
| `ogk ai …` | Optional OpenAI/Codex helpers with spending limits (`--dry-run` sends nothing) |

## What's implemented

Status as of v0.1.0. [ROADMAP.md](ROADMAP.md) lists experimental and planned work.

- **Framework:** event bus, state machine, object pool, difficulty curve, health/shield, combo tracker,
  high-score table, achievements, versioned JSON save (atomic writes and migrations), typed settings,
  audio manager, procedural SFX synth, scene manager with fade and threaded loading, one-finger input
  (touch, mouse and keyboard), 2D camera shake, locale selection, safe-area container, theme factory,
  UI kit, generated settings panel, debug overlay, perf monitor, platform helpers, test runner.
- **FOLDBACK:** complete game loop. It has a menu with an attract mode, a tutorial, HUD, pause,
  settings, results, achievements, local high scores and English/Spanish/Brazilian Portuguese text.
  Every run is replayable from its seed with `-- --seed=N`.
- **Quality:** 120 GDScript tests (unit, headless playthroughs, end-to-end scene tests) and 60 CLI tests.
  `ogk validate` reports zero findings on the repo. CI covers Python 3.10 and 3.13, gdlint, and
  Godot validation, tests, docs and benchmark.
- **Not yet:** 3D controllers, inventory, NPC behaviour, checkpoints, music, cloud saves, iOS/macOS
  export presets, and ad or IAP integrations (by design, none are mandatory). See [ROADMAP.md](ROADMAP.md).

## Measured performance

These numbers come from `benchmarks/results/`. They are CPU-only, from a headless debug build on an
Intel i5-8350U laptop, so they are **not** phone FPS figures.
The FOLDBACK game scene costs an average of 0.41 ms of CPU per frame (p99 2.0 ms) with at most
91 nodes. The web export's game data (`.pck`) is about 160 KB. See [docs/benchmarks.md](docs/benchmarks.md)
for the methodology and how to measure on a device.

## Repository layout

```
addons/opengamekit/   framework addon (copy into any Godot 4 project)
examples/foldback/    flagship game: scripts/sim (rules), scripts/view, scripts/ui, design/ (specs)
tools/ogk_cli/        Python CLI (no dependencies)
tests/godot/          headless GDScript tests     tests/cli/   pytest for the CLI
benchmarks/           benchmark scene + saved results
templates/            used by `ogk init` / `ogk scaffold`
.agents/skills/       15 Codex skills ($ogk-…)
docs/                 guides, ADRs, generated API reference (docs/api)
```

The repository root is a single Godot project, so `godot --path .` runs the demo directly.
The reasoning is in [docs/decisions/0001-single-godot-project.md](docs/decisions/0001-single-godot-project.md).

## Working with AI agents

Read [AGENTS.md](AGENTS.md). In Codex, the repository skills are available as `$ogk-gdscript`,
`$ogk-game-testing`, `$ogk-mechanic-design` and so on (see [docs/codex.md](docs/codex.md)).
The rule is the same for humans and agents: `ogk validate` and `ogk test` must pass, and results are
never claimed without being run.

## Contributing

Contributions are welcome. Start with [CONTRIBUTING.md](CONTRIBUTING.md) and the issues labelled
`good first issue`. By participating you agree to the [Code of Conduct](CODE_OF_CONDUCT.md).

## License

MIT; see [LICENSE](LICENSE). FOLDBACK contains no third-party assets ([assets/LICENSES.md](assets/LICENSES.md)).
