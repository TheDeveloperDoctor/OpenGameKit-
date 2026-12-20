# Using OpenGameKit with the Codex CLI

OpenGameKit is set up so AI coding agents can work on it safely. Three things make that work:

1. **`AGENTS.md`** at the repository root: the rules of the codebase. Codex reads it automatically.
2. **Repository skills** in `.agents/skills/`: step-by-step guides for common tasks.
3. **`ogk` commands** that give agents structured facts: `ogk context` for a project map,
   `ogk validate --json` and `ogk test` with JSON reports.

None of this is required. Codex is optional, and the rest of OpenGameKit works without it.

## Install

```bash
npm install -g @openai/codex
codex --version            # e.g. codex-cli 0.171.0
```

`ogk doctor` shows whether `codex` is on your `PATH`. Sign in or configure Codex as its own
documentation describes. Codex usage is billed through your Codex plan or OpenAI account, not by
OpenGameKit.

## AGENTS.md

[`AGENTS.md`](../AGENTS.md) is the shortest accurate description of the project. It covers the
folder layout, the commands, the workflow (orient, specify, implement, test, verify, document), the
engineering rules (ARCH001 layering, pure `RefCounted` rules, determinism, typing, 300-line files,
mobile constraints), safety rules and a definition of done. Agents are told to paste real
`ogk validate` and `ogk test` output into their reports, and never to claim results they did not
see.

Projects created with `ogk init` get their own shorter `AGENTS.md`.

## Repository skills

Codex discovers repository skills at `$REPO_ROOT/.agents/skills`. Each skill is a folder with a
`SKILL.md`, whose frontmatter `name` and `description` tell Codex when to use it. Mention a skill
explicitly with `$skill-name` in your prompt, or let Codex pick one that fits the task.

The skills in this repository:

| Skill | For |
|---|---|
| `$ogk-game-architecture` | where code belongs: framework or game, rules or presentation, ARCH001 |
| `$ogk-godot-scenes` | `.tscn` scenes, thin scripts, scene tests |
| `$ogk-gdscript` | GDScript that passes GD001–GD006, `##` docs |
| `$ogk-mechanic-design` | spec first, parameters traced to tuning, one test per rule |
| `$ogk-mobile-optimization` | GL Compatibility, pooling, redraw-on-change, safe areas |
| `$ogk-procedural-generation` | seeded fair generators with fallbacks |
| `$ogk-ui-ux` | menus, HUD, overlays, translation keys |
| `$ogk-game-testing` | `OGKTestCase` tests and reading `.ogk/reports/test.json` |
| `$ogk-bug-investigation` | reproduce with `--seed=N`, failing test first, root-cause fix |
| `$ogk-asset-pipeline` | adding licensed assets and import settings |
| `$ogk-performance-profiling` | `ogk benchmark`, baselines, profiler |
| `$ogk-game-balancing` | tuning `default_tuning.tres` with the autopilot harness |
| `$ogk-ethical-monetization` | reviewing ads and IAP against the ethics rules |
| `$ogk-accessibility` | one-finger, keyboard, reduced motion, localisation |
| `$ogk-release-prep` | release checks, version bumps, exports |

See [`.agents/skills/README.md`](../.agents/skills/README.md) for details. `ogk init` copies the skills
into new projects unless you pass `--no-skills`. The folder has a `.gdignore` one level up
(`.agents/.gdignore`), so Godot never imports it.

## Interactive use

From the repository root:

```bash
codex
```

Then give it a task, such as the example prompts below. It is a good idea to run `ogk context` first,
so `.ogk/context.md` is current.

## Non-interactive use: `ogk ai codex`

```text
ogk ai codex [--write] [--dry-run] task
```

This wraps `codex exec`, the non-interactive mode of the Codex CLI. It:

1. writes a fresh `.ogk/context.md` (the same content as `ogk context`)
2. builds a prompt that tells Codex to read `AGENTS.md` and `.ogk/context.md`, use the matching skill,
   do the task, then run `python3 scripts/ogk.py validate` and `python3 scripts/ogk.py test`, fix
   failures and summarise
3. runs `codex exec --json -o <tempfile> [--sandbox workspace-write] <prompt>` in the project root
4. prints Codex's final message (from the `-o` / `--output-last-message` file)
5. adds up token usage from the `turn.completed` events in the JSONL output (`--json`) and logs it to
   `.ogk/ai_usage.jsonl` (with no cost, because Codex bills separately)

**Sandbox:** by default `codex exec` runs with a **read-only** sandbox, so Codex can read and
analyse the code but cannot change files. Pass `--write` to add `--sandbox workspace-write`, which
lets it edit files inside the workspace. Use `--write` on a clean git branch, so you can review the
diff afterwards.

`--dry-run` shows the exact command and prompt without running anything:

```bash
ogk ai codex "add a double-tap pause" --dry-run
```

```text
/home/doctor/.local/bin/codex exec --json -o /tmp/tmp6w9u4nbt/last.txt <prompt>

Read AGENTS.md and .ogk/context.md first, and use the matching skill in .agents/skills.
Task: add a double-tap pause
When done, run `python3 scripts/ogk.py validate` and `python3 scripts/ogk.py test` and fix any failures. Summarise what changed and the test results.
```

After a real run, the last line reports usage:

```text
[codex: <input> in (<cached> cached) / <output> out; cost is billed by your Codex plan/API account and not estimated here]
```

It returns Codex's own exit code. It returns 2 if `codex` is not installed, and 1 if Codex runs
longer than the one-hour timeout.

## Example prompts

Read-only (safe to run without `--write`):

```bash
ogk ai codex "Explain how a tap becomes a fold, from OGKOneFingerInput to FoldbackPanelView, with file paths."
ogk ai codex "Review examples/foldback/scripts/view/foldback_world.gd for per-frame work that could run on signals instead."
ogk ai codex "Read .ogk/reports/test.json and explain the root cause of each failing test. Do not change code."
```

Changes (use `--write`, on a branch):

```bash
ogk ai codex --write 'Use $ogk-mechanic-design to add a near-miss bonus to FOLDBACK: passing next to a spike scores FoldbackTuning.points_near_miss times the multiplier. Spec first, one test per rule.'
ogk ai codex --write 'Use $ogk-bug-investigation: on seed 1234 the results screen sometimes shows a stale score. Reproduce with --seed=1234, write a failing test, then fix it.'
ogk ai codex --write 'Use $ogk-accessibility to audit the pause menu and fix any control that cannot be reached with the keyboard.'
```

Use single quotes in a POSIX shell when the prompt contains `$skill-name`. Inside double quotes,
the shell would try to expand `$ogk-...` as a variable.

## Reviewing agent work

Whatever the agent reports, check it yourself:

```bash
git diff
ogk validate
ogk test
```

The definition of done in `AGENTS.md` asks for 0 validation errors, passing tests with new tests for
new behaviour, and updated specs, docs and `CHANGELOG.md`.
