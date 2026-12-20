# Development progress

Maintainers and agents update this file after each milestone. Newest entries go at the top.
Every result recorded here was observed when the command was run.

## 2026-12-20: Milestone 1b, docs and skills complete

- **Codex skills:** the 15 skills in `.agents/skills/` all pass the official `quick_validate.py`.
- **Docs:** 20 docs plus the FOLDBACK README, with all relative links checked. Command output quoted
  in the tutorials was captured by actually running the commands.
- **Doc-review fixes:**
  - `ogk ai docs` now takes a file.
  - `ogk ai status` reports a bad config instead of crashing.
  - `# ogk-ignore:` accepts a reason without parentheses.
  - `ogk context` reads the Godot report, so Python-only runs no longer erase it.
  - Removed the unused `build.output_dir` key and the dead `BUILTIN_SKIP` constant.
- **Results observed:**
  - `ogk test`: 120/120.
  - `pytest tests/cli`: 62 passed.
  - `ogk validate`: 0 findings.
  - `ogk docs --check`: up to date.
  - Secrets/PII scan: clean.
- **Definition of Done for v0.1.0:** met. The only open step is committing and publishing, which waits for a maintainer.

## 2026-12-20 — Milestone 1: v0.1.0 vertical slice

**Environment:** Linux, Godot 4.7.2.stable, Python 3.14.4, Intel i5-8350U.

| Phase | Status | Evidence |
|---|---|---|
| 1. Inspect repo and environment | ✅ | The repo held only a README. Godot 4.7.2, export templates, gdtoolkit and the Codex CLI were present |
| 2. Architecture and acceptance criteria | ✅ | `AGENTS.md`, `examples/foldback/design/game.json` (acceptance list), ADRs in `docs/decisions/` |
| 3. Repo structure, docs, test infrastructure | ✅ | `OGKTestCase` + runner, pytest suite, CI workflow |
| 4. Framework core | ✅ | 24 `OGK*` classes, 83 framework tests |
| 5. FOLDBACK | ✅ | Played in a browser from the Web export: menu → tutorial → run → results → retry |
| 6. CLI and Codex skills | ✅ | All 10 commands run against this repo and against a fresh `ogk init` project |
| 7. Tests and fixes | ✅ | See the results below |
| 8. DX polish and release prep | 🧪 | Docs written. Nothing has been committed or released (that needs maintainer approval) |

**Results observed:**
- `ogk test`: 120/120 GDScript tests passed, with 0 runtime script errors.
- `pytest tests/cli`: 60 passed (62 after milestone 1b).
- `ogk validate --godot`: 0 errors, 0 warnings.
- `gdlint`: no problems. `gdformat --check`: 70 files unchanged.
- `ogk build Web` / `ogk build Linux`: exported. The exported Linux binary ran headless without errors,
  and the Web build ran in Chrome with no console errors or warnings.
- `ogk benchmark` (`benchmarks/results/20261220-050731.json`, CPU-only headless debug build): game scene
  averaged 0.413 ms per frame with p99 2.013 ms and 91 peak nodes. Panel generation took 215 µs per panel.

**Bugs found and fixed during this milestone:**
- **Design flaw:** with 3 lanes the centre lane is its own mirror image, so folding could never help a
  player standing in it. Tests exposed this, and the lane count moved to 4 (ADR 0003).
- `ogk test` skipped Godot's import step after `ogk scaffold` created a new `class_name`. Import is
  now triggered whenever any source file is newer than the class cache.
- UI collapsed to the top-left corner: `set_anchors_preset` on in-tree controls keeps zero size.
  Switched to `set_anchors_and_offsets_preset`.
- `gdformat` produced a lambda layout that Godot 4.7 cannot parse. Callbacks are now named methods.
- The emulated-mouse event from a touch would have double-fired taps. These events are now ignored.

**Next:** see ROADMAP.md Month 2–3. The priorities are on-device Android verification,
input-replay tests and an inventory/power-up system.
