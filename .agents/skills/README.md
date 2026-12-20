# OpenGameKit repository skills

Codex discovers these skills automatically from `.agents/skills/<name>/SKILL.md`. Each skill holds repo-specific guidance: real classes, files, commands and rule IDs from this repository.

## Using a skill
- **Explicitly:** mention it with `$skill-name` in your prompt, e.g. `Use $ogk-bug-investigation to fix the pause bug on seed 1234.`
- **Implicitly:** Codex reads each skill's `name` and `description` and loads the matching skill when a task fits.
- `ogk init` copies this folder into new projects (skip it with `--no-skills`).

Each skill is `SKILL.md` (frontmatter + workflow, standards, validation commands, examples and completion checklist) plus `agents/openai.yaml` (UI name, short description, default prompt). Some skills also have `references/` for longer material.

## Index
| Skill | Use it to |
|---|---|
| [`$ogk-game-architecture`](ogk-game-architecture/SKILL.md) | Decide where code belongs: framework vs game, rules vs presentation, `OGK` services, ARCH001 layering. |
| [`$ogk-godot-scenes`](ogk-godot-scenes/SKILL.md) | Create or edit `.tscn` scenes with thin scripts, layer order, pause safety and scene tests. |
| [`$ogk-gdscript`](ogk-gdscript/SKILL.md) | Write GDScript that passes GD001-GD006, has `##` docs for `ogk docs`, and avoids per-frame work. |
| [`$ogk-mechanic-design`](ogk-mechanic-design/SKILL.md) | Specify a mechanic in JSON first, trace parameters to tuning (SPEC004), then implement and test each rule. |
| [`$ogk-mobile-optimization`](ogk-mobile-optimization/SKILL.md) | Apply GL Compatibility, pooling, redraw-on-change, safe-area and input-latency patterns. |
| [`$ogk-procedural-generation`](ogk-procedural-generation/SKILL.md) | Build seeded, fair generators (rejection sampling plus fallback) with determinism and statistical tests. |
| [`$ogk-ui-ux`](ogk-ui-ux/SKILL.md) | Build menus, HUD and overlays with `OGKUIKit`, `FoldbackOverlay`, translation keys and input pass-through. |
| [`$ogk-game-testing`](ogk-game-testing/SKILL.md) | Write deterministic `OGKTestCase` tests and read `.ogk/reports/test.json`. |
| [`$ogk-bug-investigation`](ogk-bug-investigation/SKILL.md) | Reproduce with `--seed=N` and reports, write a failing test first, then fix the root cause. |
| [`$ogk-asset-pipeline`](ogk-asset-pipeline/SKILL.md) | Add assets with a license record (`assets/LICENSES.md`), proper import settings and `.gdignore`. |
| [`$ogk-performance-profiling`](ogk-performance-profiling/SKILL.md) | Run `ogk benchmark`, compare baselines, and state what CPU-only headless numbers can't show. |
| [`$ogk-game-balancing`](ogk-game-balancing/SKILL.md) | Tune `default_tuning.tres` and the difficulty curve using the autopilot playthrough harness. |
| [`$ogk-ethical-monetization`](ogk-ethical-monetization/SKILL.md) | Review monetization ideas: no pay-to-win, energy, forced waits or mandatory ads (FOLDBACK has none). |
| [`$ogk-accessibility`](ogk-accessibility/SKILL.md) | Check one-finger, keyboard, focus, colour, reduced-motion and localisation support. |
| [`$ogk-release-prep`](ogk-release-prep/SKILL.md) | Run the release gate, bump the three version strings, update the changelog and export presets. |

## Maintaining skills
- Every class, file, command and rule ID a skill mentions must exist. Re-check them after refactors (`python3 scripts/ogk.py context` gives the current class map).
- Validate a skill's format with the Codex skill-creator validator, `quick_validate.py <skill-dir>`.
- This folder has a `.gdignore` one level up (`.agents/.gdignore`), so Godot never imports it.
