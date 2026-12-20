# OpenGameKit documentation

OpenGameKit is three things in one repository:

- **The framework**, a Godot 4 addon in [`addons/opengamekit`](../addons/opengamekit). It holds reusable,
  tested systems: input, saves, settings, audio, scores, achievements, UI helpers and a test runner.
- **FOLDBACK**, a one-finger arcade game in [`examples/foldback`](../examples/foldback) that is built on the
  framework. See [its README](../examples/foldback/README.md).
- **`ogk`**, a Python command line tool in [`tools/ogk_cli`](../tools/ogk_cli) with no dependencies. It
  checks, tests, benchmarks, exports and scaffolds projects. Run it without installing anything:
  `python3 scripts/ogk.py <command>`.

Everything works offline and without an API key. The AI features are optional extras.

## Start here

| If you want to... | Read |
|---|---|
| Get the demo running in about 5 minutes | [quickstart.md](quickstart.md) |
| Install Godot, Python and export templates properly | [installation.md](installation.md) |
| Export to Web, Linux, Windows or Android | [platforms.md](platforms.md) |
| Make your own game from the starter template | [tutorials/first-game.md](tutorials/first-game.md) |
| Fix an error you are seeing | [troubleshooting.md](troubleshooting.md) |

## Guides

- [architecture.md](architecture.md): how the layers fit together, with diagrams. Covers determinism,
  pooling and saves.
- [cli.md](cli.md): every `ogk` command and flag, exit codes and the files in `.ogk/`.
- [validation-rules.md](validation-rules.md): what each `ogk validate` rule ID means and how to fix it.
- [testing.md](testing.md): writing `OGKTestCase` tests, headless gameplay tests and scene tests.
- [benchmarks.md](benchmarks.md): how the benchmark works, the measured numbers and their limits.
- [design-specs.md](design-specs.md): the JSON game and mechanic spec format.

## Tutorials

- [tutorials/first-game.md](tutorials/first-game.md): create a project with `ogk init` and change a rule.
- [tutorials/new-mechanic.md](tutorials/new-mechanic.md): add a mechanic with a spec, logic and tests.
- [tutorials/using-framework-systems.md](tutorials/using-framework-systems.md): short recipes for each
  framework system.

## AI tools (optional)

- [codex.md](codex.md): working on this repo with the Codex CLI, `AGENTS.md` and repository skills.
- [ai-integration.md](ai-integration.md): `ogk ai`, model choice, cost estimates and spending limits.

## Reference

- [api/README.md](api/README.md): the API reference, generated from `##` doc comments by `ogk docs`.
  Do not edit files in `docs/api/` by hand.
- [Architecture decision records](decisions/):
  - [0001: the repository root is a single Godot project](decisions/0001-single-godot-project.md)
  - [0002: GL Compatibility renderer](decisions/0002-gl-compatibility-renderer.md)
  - [0003: FOLDBACK uses four lanes](decisions/0003-foldback-four-lanes.md)
- [../AGENTS.md](../AGENTS.md): the engineering rules, written for AI agents and humans.
- [../ROADMAP.md](../ROADMAP.md): what is implemented, experimental and planned.

## What is not included yet

These features do **not** exist in the code today. Please do not expect them:

- iOS and macOS export presets (you need Xcode and signing, and no preset is set up yet)
- a music system (there is a hidden `music_volume` setting and a `Music` audio bus, but nothing plays music)
- cloud saves, online leaderboards, ads, in-app purchases
- translations beyond English, Spanish and Brazilian Portuguese (`en`, `es`, `pt_BR`)
- 3D controllers or 3D gameplay systems (the framework is aimed at 2D mobile games)

See [ROADMAP.md](../ROADMAP.md) for what is planned.
