# `ogk` command reference

`ogk` is a Python 3.10+ command line tool with no dependencies. Run it from anywhere inside a
project. It walks up from the current folder until it finds `project.godot`.

```bash
python3 scripts/ogk.py <command> [options]   # no install needed (from the repo root)
ogk <command> [options]                      # after: pipx install -e tools/ogk_cli
ogk --version                                # ogk 0.1.0
ogk <command> --help
```

## Exit codes

| Code | Meaning |
|---|---|
| `0` | Success |
| `1` | The command ran and found failures (validation errors, failed tests, a benchmark regression, a failed export) |
| `2` | Usage or environment error: bad arguments, Godot not found, no `project.godot`, missing export templates, unknown preset, AI budget or key problems |
| `130` | Interrupted with Ctrl+C |

`ogk ai codex` returns the exit code of `codex` itself.

## Commands at a glance

| Command | Starts Godot? | Purpose |
|---|---|---|
| [`init`](#ogk-init) | no | Create a new game project |
| [`doctor`](#ogk-doctor) | only `--version` | Check the toolchain |
| [`context`](#ogk-context) | no | Write a project map for humans and AI agents |
| [`validate`](#ogk-validate) | only with `--godot` | Static checks |
| [`test`](#ogk-test) | yes | Headless GDScript tests (and pytest) |
| [`benchmark`](#ogk-benchmark) | yes | CPU frame-time benchmark |
| [`build`](#ogk-build) | yes | Export a preset |
| [`scaffold`](#ogk-scaffold) | no | Generate a mechanic or scene |
| [`docs`](#ogk-docs) | no | Generate `docs/api/` |
| [`ai`](#ogk-ai) | no | Optional OpenAI / Codex helpers |

## `ogk init`

```text
ogk init [--id ID] [--title TITLE] [--no-skills] path
```

Creates a new project at `path`. The folder must not exist or must be empty, otherwise you get exit 2.
`ogk init` renders `templates/new_game/` and copies `addons/opengamekit`. It also copies
`.agents/skills` unless you pass `--no-skills`.

| Option | Default |
|---|---|
| `--id` | folder name, lower-cased, `-` and spaces become `_`. Must be snake_case |
| `--title` | derived from the id (`my_game` → `My Game`) |
| `--no-skills` | copy the skills |

```bash
ogk init ../my_game
ogk init ../space-hop --title "Space Hop"      # id: space_hop
```

See [tutorials/first-game.md](tutorials/first-game.md).

## `ogk doctor`

```text
ogk doctor [--json]
```

Checks Python, the project, the Godot version (against `godot.min_version` in `ogk.json`), export
templates, the import cache, `gdlint`, `codex`, `git`, `OPENAI_API_KEY` (whether it is set, never
its value) and the Android SDK (`ANDROID_HOME` / `ANDROID_SDK_ROOT`). Exit 1 if any check is a
failure (`✘`). Warnings (`!`) do not fail. `--json` prints a list of
`{name, status, detail, fix}`.

## `ogk context`

```text
ogk context [--stdout] [--json]
```

Scans the project and writes `.ogk/context.md` (for reading) and `.ogk/context.json` (for tools).
They contain: the main scene, renderer, viewport, autoloads, the last test result, each game's
mechanics, and every class with its signals and public methods. They also list scenes with their
node trees and test files with test counts. Everything comes from the files on disk, so the map
cannot drift from the code.

```text
wrote /home/doctor/Desktop/OpenGameKit/.ogk/context.md (21,985 chars) and context.json [44 classes, 6 scenes, 19 test files]
```

`--stdout` prints the markdown instead of writing files. `--stdout --json` prints the JSON.
Run this before asking an AI agent to change code.

## `ogk validate`

```text
ogk validate [--json] [--strict] [--godot]
```

Runs static checks over the folders in `ogk.json` → `validate.roots`: typing, layering, `res://`
references, project settings and design specs. Every finding has a stable rule ID, explained in
[validation-rules.md](validation-rules.md).

| Option | Effect |
|---|---|
| `--json` | machine-readable output: `{tool, summary: {error, warning, info}, findings: [{rule, severity, message, file, line, hint}], scripts}` |
| `--strict` | warnings also cause exit 1 |
| `--godot` | also loads every script in Godot and reports compile errors as GODOT001 (slower, authoritative) |

```text
[ERROR] GD001 game/bad.gd:7: func go() has no return type
    hint: add `-> void` or the returned type
[WARNING] GD006 game/bad.gd:2: TODO/FIXME without an issue link
    hint: link an issue (e.g. `# TODO(#42): ...`) or remove it
ogk validate: 3 errors, 1 warning, 0 infos
```

Exit 0 when there are no errors (and no warnings with `--strict`), otherwise 1.

## `ogk test`

```text
ogk test [--suite {godot,python,all}] [--filter FILTER] [--report REPORT] [--reimport] [--json]
```

Runs the headless GDScript tests in `tests.godot_dirs` (from `ogk.json`). It runs Godot's import
step first if needed, and passes `--ogk-save-path=user://ogk_test_save.json` so the player's save is
never touched.

| Option | Effect |
|---|---|
| `--suite` | `godot` (default), `python` (pytest on `tests.python`) or `all` |
| `--filter` | run only tests whose file path + method name contains this text. Also passed to pytest as `-k` |
| `--report` | where to write the combined report (default `.ogk/reports/test.json`) |
| `--reimport` | force Godot's import step first |
| `--json` | print the full report JSON |

```bash
ogk test
ogk test --filter test_foldback_sim
ogk test --suite all
```

Exit 0 only when every test passes **and** Godot printed no `SCRIPT ERROR` lines. A run with script
errors fails even if all tests pass. Details in [testing.md](testing.md).

## `ogk benchmark`

```text
ogk benchmark [--frames FRAMES] [--seed SEED] [--save] [--compare COMPARE] [--threshold THRESHOLD] [--json]
```

Runs `benchmarks.scene` from `ogk.json` headless and writes `.ogk/reports/benchmark.json`.

| Option | Default | Effect |
|---|---|---|
| `--frames` | 1800 | game-scene frames to simulate (minimum 60) |
| `--seed` | 7 | run seed |
| `--save` | off | also copy the result to `benchmarks/results/<YYYYmmdd-HHMMSS>.json` |
| `--compare` | none | baseline JSON file to compare against |
| `--threshold` | 15.0 | percent slowdown of `game_scene` p50/p95/p99 counted as a regression |
| `--json` | off | print `{report, regressions}` |

Exit 1 if the benchmark failed or any compared metric regressed. Exit 2 if no benchmark scene is
configured. Methodology and numbers: [benchmarks.md](benchmarks.md).

## `ogk build`

```text
ogk build [--out OUT] [--debug] [preset]
```

With no preset, lists the presets in `export_presets.cfg` (exit 1 if there are none). With a preset,
it checks that export templates are installed (exit 2 if not), imports if needed and exports.

| Option | Effect |
|---|---|
| `--out` | override the preset's `export_path` |
| `--debug` | `--export-debug` instead of `--export-release` |

Unknown preset: `ogk: unknown preset 'Nope'. Available: Web, Linux, Windows, Android` (exit 2).
See [platforms.md](platforms.md).

## `ogk scaffold`

```text
ogk scaffold mechanic [--game GAME] [--summary SUMMARY] name
ogk scaffold scene    [--game GAME] [--root {Node,Node2D,Node3D,Control,CanvasLayer}] name
```

`name` must be snake_case. `--game` picks a game id from `ogk.json` (default: the first game).
Existing files are never overwritten (exit 2).

`scaffold mechanic` creates, for game `<g>` and mechanic `<m>`:

- `<game path>/design/mechanics/<m>.json`: a mechanic spec (in the folder next to the game spec)
- `<game path>/scripts/mechanics/<m>.gd`: class `<G><M>` (PascalCase), a `RefCounted` with a
  `triggered` signal and `trigger()`
- `tests/godot/<g>/test_<m>.gd`: two passing tests and one `pending()` test
- and it appends the spec to the game spec's `mechanics` list

`scaffold scene` creates `<game path>/scenes/<name>.tscn` and a thin script
`<game path>/scripts/<name>.gd` (root type from `--root`, default `Node2D`).

Walkthrough: [tutorials/new-mechanic.md](tutorials/new-mechanic.md).

## `ogk docs`

```text
ogk docs [--source SOURCE] [--out OUT] [--check]
```

Generates one markdown page per `class_name` in `--source` (default `addons/opengamekit`) into
`--out` (default `docs/api`), plus an index. Pages are built from `##` doc comments, with BBCode like
`[code]` converted to markdown. Stale pages are deleted. `--check` writes nothing and exits 1 if
any page is out of date (`docs up to date (25 pages)` otherwise), which is useful in CI.

## `ogk ai`

```text
ogk ai status
ogk ai {ask,spec} [--model M] [--max-output-tokens N] [--dry-run] [--out FILE] question
ogk ai explain    [--model M] [--max-output-tokens N] [--dry-run] [--out FILE] [question]
ogk ai {diagnose,perf,review,test,docs} [--model M] [--max-output-tokens N] [--dry-run] [--out FILE] file [question]
ogk ai codex [--write] [--dry-run] task
```

Optional. Needs `OPENAI_API_KEY` for the OpenAI tasks, or the Codex CLI for `ogk ai codex`.
`--dry-run` prints the exact prompt and a worst-case cost, and sends nothing. Full details:
[ai-integration.md](ai-integration.md) and [codex.md](codex.md).

## The `.ogk/` folder

All local outputs go to `.ogk/` in the project root. It is git-ignored: do not commit it.

| File | Written by | Contents |
|---|---|---|
| `.ogk/context.md` | `ogk context`, `ogk ai codex` | project map in markdown |
| `.ogk/context.json` | `ogk context` | the same map as JSON |
| `.ogk/reports/test.json` | `ogk test` | combined report: `{tool, suites: {godot, python}, ok}` |
| `.ogk/reports/godot_tests.json` | `ogk test` | the raw report from the Godot test runner |
| `.ogk/reports/benchmark.json` | `ogk benchmark` | latest benchmark result |
| `.ogk/ai_usage.jsonl` | `ogk ai` | one line per AI request: time, command, model, tokens, cost |
| `.ogk/ai.json` | you (optional) | AI settings: model, budgets, prices. Never put keys here |

`--report` can move `test.json`. `godot_tests.json` is always written next to it.

## `ogk.json`

The project manifest. Missing keys fall back to defaults. The OpenGameKit repo uses:

```json
{
  "name": "OpenGameKit",
  "godot": {"min_version": "4.4", "tested_version": "4.7.2"},
  "games": [{"id": "foldback", "path": "examples/foldback", "spec": "examples/foldback/design/game.json"}],
  "tests": {"godot_dirs": ["res://tests/godot"], "python": "tests/cli"},
  "validate": {"roots": ["addons", "examples", "tests", "benchmarks"], "framework_root": "addons/opengamekit",
               "max_file_lines": 300, "ignore": []},
  "benchmarks": {"scene": "res://benchmarks/foldback_benchmark.tscn", "results_dir": "benchmarks/results"}
}
```

`validate.ignore` takes glob patterns of project-relative paths (for example `"addons/thirdparty/*"`)
that `ogk validate` skips. `ogk build` writes to each preset's `export_path` in `export_presets.cfg`.
