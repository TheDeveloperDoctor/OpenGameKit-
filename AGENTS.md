# AGENTS.md — working in OpenGameKit

This file tells AI coding agents (Codex, Claude Code, Cursor, …) how to work in this
repository. Humans should read it too: it is the shortest accurate description of how
the project is put together.

## 1. What this repository is

- `addons/opengamekit/`: the **framework**, a reusable Godot 4 addon. It has no
  knowledge of any game.
- `examples/foldback/`: **FOLDBACK**, the flagship one-finger arcade game built on the framework.
- `tools/ogk_cli/`: the **`ogk` CLI** (Python 3.10+, no dependencies): context, validation,
  tests, benchmarks, builds, scaffolding and optional AI helpers.
- `tests/godot/`: headless GDScript tests (`OGKTestCase`). `tests/cli/`: pytest tests for the CLI.
- `benchmarks/`: benchmark scene. `templates/`: files used by `ogk init` and `ogk scaffold`.
- `.agents/skills/`: repository skills in Codex format (`$skill-name`).
- `docs/`: guides. `docs/api/` is **generated** by `ogk docs`, so never edit it by hand.

The repository root is one Godot project (`project.godot`). The reason is in
[docs/decisions/0001-single-godot-project.md](docs/decisions/0001-single-godot-project.md).

## 2. Commands

Run every command from the repository root. Without installing anything, use `python3 scripts/ogk.py <cmd>`.
After `pipx install -e tools/ogk_cli` you can use `ogk <cmd>` instead.

| Goal | Command |
|---|---|
| Check the toolchain | `ogk doctor` |
| Get a current project map (read it before you change code) | `ogk context` → `.ogk/context.md` |
| Run static checks (typing, layering, scene refs, specs) | `ogk validate` (add `--godot` to compile every script, `--json` for machine output) |
| Run headless tests | `ogk test` (writes `.ogk/reports/test.json`); `ogk test --suite all` adds pytest |
| Run one test file or test | `ogk test --filter test_foldback_sim` |
| Benchmark | `ogk benchmark` (CPU-only, headless) |
| Export | `ogk build` lists presets; `ogk build Web` |
| Regenerate API docs | `ogk docs` (CI runs `ogk docs --check`) |
| New mechanic | `ogk scaffold mechanic <snake_name> --game foldback` |
| New scene | `ogk scaffold scene <snake_name> --root Control` |
| Play | `godot --path .` |

## 3. Workflow for every change

1. **Orient.** Run `ogk context` and read `.ogk/context.md`. Then read the files you will touch.
   If a skill in `.agents/skills/` matches the task, follow it.
2. **Specify.** For gameplay changes, update or add the mechanic spec in
   `examples/<game>/design/mechanics/*.json` first. Rules are single testable sentences.
3. **Implement.** Keep the change small and follow §4.
4. **Test.** Add or extend `OGKTestCase` tests that cover the happy path, edge cases and failures.
   Bug fixes start with a failing test that reproduces the bug.
5. **Verify.** `ogk validate` and `ogk test` must both pass. Paste their real summary lines
   into your report. Never claim a result you did not observe.
6. **Document.** Update docs for behaviour you changed. If you changed `##` doc comments in the
   addon, run `ogk docs`. Add a line to `CHANGELOG.md` under *Unreleased*.

## 4. Engineering rules

**Architecture**
- Framework code (`addons/opengamekit`) must never reference game code: no `res://examples/...`
  paths and no game class names. `ogk validate` enforces this as ARCH001. Use signals,
  `OGK.events`, callables or resources to invert dependencies.
- Game rules live in pure `RefCounted` classes with no nodes, input or audio (for example
  `FoldbackSim` and `FoldbackPanelGenerator`). Nodes only present state and forward input.
  This separation is what makes headless tests, replays and the autopilot possible.
- Prefer composition: small components and callables over deep inheritance.
- Determinism: randomness comes from a seeded `RandomNumberGenerator` owned by the system.
  Never use global `randf()` in rules code.
- Tuning numbers belong in resources (`examples/foldback/data/default_tuning.tres`), not in code.
  Every spec parameter's `source` must name a real `Class.member` (rule SPEC004).

**GDScript**
- Static typing everywhere: typed parameters, return types (`-> void` included) and typed
  members (GD001–GD003). Use `:=` only when the type is obvious.
- Prefix framework classes with `OGK` and game classes with the game name (`Foldback…`).
- Write `##` doc comments on every public class and method; they become the API docs.
- Avoid per-frame work: drive updates with signals, timers or `set_process(true)` only while
  needed. Redraw with `queue_redraw()` on change, not every frame.
- Pool frequently created nodes with `OGKObjectPool`. Do not instance nodes mid-run.
- Files stay under 300 lines (GD005). Split them by responsibility.
- No `print()` in framework code (GD004). Use `push_warning` and `push_error`. Do not swallow errors.
- `# ogk-ignore: RULE (reason)` suppresses a finding on that line. On lines 1–3 it applies to the
  whole file. Always give the reason.

**Mobile**
- Renderer is GL Compatibility (it runs on Web and low-end Android). Draw with simple shapes or
  compressed textures and keep draw calls low.
- Touch targets are at least 88 px in the 720×1280 base viewport. Respect safe areas
  (`OGKSafeAreaContainer`).
- Every control must also work with one finger and with the keyboard (`ui_accept`).

**Tests**
- Tests extend `OGKTestCase`, live in `tests/godot/<area>/test_<subject>.gd` and use `test_*` methods.
- A test with no assertions fails. Use `pending("reason")` for specified but unimplemented behaviour.
- Tests must be deterministic: fixed seeds and a fixed `delta`. Drive scenes by calling
  `_process(DT)` with processing disabled (see `tests/godot/foldback/test_game_scene.gd`).
- Tests never touch the player's save. `ogk test` passes `--ogk-save-path=user://ogk_test_save.json`.

## 5. Safety and honesty

- Never commit secrets. AI keys come only from `OPENAI_API_KEY`, and `ogk ai` refuses config
  files that contain keys. `.ogk/` is git-ignored.
- Only add assets you can license. FOLDBACK uses procedural visuals and `OGKSfxSynth` sounds,
  so it ships no third-party assets. Record any new asset's license in `assets/LICENSES.md`.
- Do not fabricate benchmark numbers, test results, APIs or model names. If you cannot run
  something, say so.
- Monetization must stay ethical: no pay-to-win, no energy systems, no forced waiting and no
  mandatory ads (see `.agents/skills/ogk-ethical-monetization`).
- Do not push, publish or create releases unless a human asks you to.

## 6. Where things are

| Need | Look at |
|---|---|
| Service hub (events, save, settings, audio, scenes) | `addons/opengamekit/core/ogk.gd` (autoload `OGK`) |
| One-finger input | `addons/opengamekit/input/one_finger_input.gd` |
| Persistence | `addons/opengamekit/persistence/` (JSON, atomic writes, migrations) |
| Test runner | `addons/opengamekit/testing/` |
| FOLDBACK rules | `examples/foldback/scripts/sim/` |
| FOLDBACK visuals | `examples/foldback/scripts/view/` |
| FOLDBACK design specs | `examples/foldback/design/` |
| Validation rule IDs | `docs/validation-rules.md` |
| Status: implemented, experimental, planned | `ROADMAP.md`, `PROGRESS.md` |

## 7. Definition of done for an agent task

- [ ] `ogk validate` reports 0 errors.
- [ ] `ogk test` passes, with new tests for new behaviour.
- [ ] Specs, docs and `CHANGELOG.md` are updated where behaviour changed.
- [ ] Your summary lists the changed files and the real test/validate output.
