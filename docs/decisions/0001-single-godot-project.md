# ADR 0001: The repository root is a single Godot project

- **Status:** accepted
- **Date:** 2026-12-20

## Context

OpenGameKit holds four kinds of Godot content: the framework addon, the FOLDBACK example, the
headless tests and the benchmark scene. It also holds non-Godot material: the Python CLI, docs,
templates for `ogk init` and `ogk scaffold`, CI files and agent skills.

The suggested layout for projects like this is a monorepo with separate folders (for example
`/apps` and `/packages`), each Godot project with its own `project.godot`. For OpenGameKit that
would mean at least three Godot projects: one for the example, one for the tests, perhaps one for
benchmarks. Each would need its own copy of, or link to, the addon.

## Decision

The repository root is **one** Godot project. `project.godot` sits at the top level and covers:

- `addons/opengamekit/`: the framework
- `examples/foldback/`: the demo game, and also the main scene (`run/main_scene` is
  `res://examples/foldback/scenes/menu.tscn`)
- `tests/godot/`: GDScript tests
- `benchmarks/`: the benchmark scene

Folders that are not Godot content contain a `.gdignore` file, so Godot neither scans nor imports
them: `tools/`, `docs/`, `templates/`, `scripts/`, `.github/`, `.agents/` and `build/`. The CLI's
scanners (`ogk validate`, `ogk context`, `ogk docs`) skip `.gdignore` folders in the same way.

This is a **deliberate deviation** from the suggested multi-project layout.

## Reasons

1. **One import cache.** The addon, example, tests and benchmarks share one `.godot/` folder. A
   `class_name` added to the framework is visible to the game and the tests after a single import.
   With separate projects, every project needs its own import, and the copies of the addon can drift
   apart.
2. **The demo runs with one command.** `godot --path .` from the root opens FOLDBACK. There is no
   need to find the right subfolder.
3. **Tests run against the real code.** `tests/godot/foldback/test_game_scene.gd` loads
   `res://examples/foldback/scenes/game.tscn` directly, and the benchmark does the same. There is no
   copying or symlinking (symlinks also behave badly on Windows).
4. **Simple tools.** `ogk` finds the project by walking up to the first `project.godot`, and every
   command works from the root. `ogk.json` lists the game and its paths, so commands do not have to
   guess.
5. **The framework rule is still enforced.** Separate projects would make "the framework never
   depends on the game" automatic. In one project, the same guarantee comes from `ogk validate`
   rule ARCH001, which fails on any `res://` path or game class name inside `addons/opengamekit`.
   `ogk init` copies the addon into a new project, which proves that it stands alone.

## Consequences

- Exports would include tests and benchmarks unless they are filtered. Every preset in
  `export_presets.cfg` sets `exclude_filter="tests/*, benchmarks/*"`.
- A new top-level folder that is not Godot content needs a `.gdignore`, or Godot will scan it.
  `ogk build` adds one automatically to the top folder it exports into.
- Contributors must not add game-specific code to the addon. ARCH001 catches mistakes, and code
  review catches the rest.
- Supporting a second example game means adding another folder under `examples/` and another entry
  in `ogk.json` → `games`. No restructuring is needed.

## Alternatives considered

- **Separate Godot projects per example, with the addon symlinked or copied.** Rejected for
  duplicated import caches, symlink problems on Windows, and drift between copies.
- **A Godot project only in `examples/foldback/`, with tests inside it.** Rejected, because framework
  tests would then live inside one game, and the framework could not be tested on its own.
