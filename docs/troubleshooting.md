# Troubleshooting

These are real failure modes, with the messages you will actually see. Start with
`ogk doctor`, because it catches most setup problems.

## `Identifier "OGKEventBus" not declared` on a fresh clone

You cloned the repository, or ran `ogk init`, and started Godot headless straight away:

```text
SCRIPT ERROR: Parse Error: Identifier "OGKEventBus" not declared in the current scope.
          at: GDScript::reload (res://addons/opengamekit/core/ogk.gd:20)
SCRIPT ERROR: Parse Error: Could not find type "OGKSaveStore" in the current scope.
          at: GDScript::reload (res://addons/opengamekit/core/ogk.gd:21)
```

**Cause:** Godot learns about `class_name` classes during its **import** step, which writes
`.godot/global_script_class_cache.cfg`. A fresh clone has no `.godot/` folder, because it is
git-ignored.

**Fix:** run `ogk test` (it imports automatically when the cache is missing or stale), or import by
hand:

```bash
godot --headless --path . --import
```

Opening the project in the editor once also works. `ogk doctor` shows `Import cache  missing (fresh
clone)` in this state. If a class you just added is still "not declared", force a fresh import with
`ogk test --reimport`.

## "Cannot infer the type" parse errors

```text
Parse Error: Cannot infer the type of "v" variable because the value doesn't have a set type.
```

**Cause 1, the common one:** `:=` needs a value whose type Godot knows when it parses the script.
Values from a `Dictionary`, an untyped `Array`, `get()` or `call()` are `Variant`:

```gdscript
var d := {"a": 1}
var v := d["a"]            # error: d["a"] is a Variant
```

**Fix:** declare the type, and cast if needed:

```gdscript
var v: int = d["a"]
var sim: FoldbackSim = _game.get("sim")
var panel := _pool.acquire() as FoldbackPanelView
```

**Cause 2:** the error appears together with "Identifier ... not declared" errors. Then it is a
knock-on effect of the missing import (see the section above), not a real typing problem.

`ogk validate` alone does not catch this, because the Python scanner is not a full parser. Use
`ogk validate --godot` (rule GODOT001), or run `ogk test`, which reports `SCRIPT ERROR` lines.

## Godot is not found

```text
ogk: error: Godot 4 not found. Install it from https://godotengine.org/download and add it to PATH, or set $OGK_GODOT.
```

`ogk` looks for `$OGK_GODOT`, then `godot`, `godot4`, `Godot`, `godot.exe` or `Godot.exe` on `PATH`,
then (on macOS) `/Applications/Godot.app`. Downloaded binaries have long names such as
`Godot_v4.7.2-stable_linux.x86_64`, so they are not found automatically.

```bash
export OGK_GODOT="$HOME/Apps/Godot_v4.7.2-stable_linux.x86_64"       # Linux / macOS
```

```powershell
setx OGK_GODOT "C:\Tools\Godot\Godot_v4.7.2-stable_win64.exe"        # Windows (new terminals)
```

If `OGK_GODOT` points to a file that does not exist, `ogk doctor` shows
`✘ Godot  $OGK_GODOT points to /nope/godot, which does not exist`. Fix or unset the variable.
Details: [installation.md](installation.md).

## Export templates missing

`ogk build` stops with exit code 2 and a message in this format:

```text
ogk: export templates for 4.7.2.stable not installed at /home/you/.local/share/godot/export_templates/4.7.2.stable.
     Godot editor → Editor → Manage Export Templates → Download and Install.
```

Templates must match your Godot version **exactly**, including `stable`. After you upgrade Godot,
install them again. Offline option: download the `.tpz` file once and use **Install from File** in
the same dialog. See [installation.md](installation.md#export-templates).

## `pip install` fails with externally-managed-environment

On recent Debian, Ubuntu, Fedora, Arch, Homebrew Python and others:

```text
error: externally-managed-environment
```

This is PEP 668: the system Python refuses `pip install` outside a virtual environment. Remember
that **the CLI needs no installation**: `python3 scripts/ogk.py <command>` always works. If you want
the `ogk` command:

```bash
pipx install -e tools/ogk_cli                 # recommended
# or a virtual environment:
python3 -m venv .venv && . .venv/bin/activate && pip install -e "tools/ogk_cli[dev]"
```

Do not use `--break-system-packages`.

## The web build shows a blank page or an error when opened from disk

Opening `build/web/index.html` by double-clicking it loads it as `file://`, and browsers block
what the page needs. Serve it over HTTP:

```bash
python3 -m http.server 8000 --directory build/web
# open http://localhost:8000
```

The FOLDBACK web preset is single-threaded (`variant/thread_support=false`), so it does not need
special cross-origin isolation headers. Any static host works. See [platforms.md](platforms.md#web).

## Warning about a leaked `AudioStreamPlaybackWAV` at exit

When Godot runs headless (for example during tests), it can report at exit that one
`AudioStreamPlaybackWAV` leaked. This is a **known, harmless** issue: the process is ending, and
the operating system frees the memory. Tests are not affected and `ogk test` still passes. The
cause has not been found yet. It is listed under known limitations in
[ROADMAP.md](../ROADMAP.md). `OGKAudioManager.stop_all()` already releases its voices on
`_exit_tree()`.

## Tests pass but `ogk test` says FAIL

The summary line shows `0 failed`, but a non-zero count of `runtime script errors`, and the last line
is `FAIL — report: ...`. Above it are lines like this real one:

```text
[SCRIPT ERROR] Invalid call. Nonexistent function 'check' in base 'RefCounted (FoldbackNearMiss)'.  FoldbackSim._check_near_miss (res://examples/foldback/scripts/sim/foldback_sim.gd:211)
```

`ogk test` fails a run when Godot printed any `SCRIPT ERROR`, even if every assertion passed. These
are real bugs: an invalid call, a null access or a parse error in a script that a test loaded. Read
the `[SCRIPT ERROR]` lines, or `runtime_errors` in `.ogk/reports/test.json`.

## `test made no assertions`

A test that runs no `assert_*` fails on purpose. Either add an assertion, or mark unfinished work
with `pending("reason")`. See [testing.md](testing.md).

## WARNING lines during tests

Lines such as `WARNING: OGKSaveStore: corrupt save at user://ogk_unit_save_store.json, moved aside`
come from tests that check failure handling on purpose. They are expected.

## `# ogk-ignore:` does not suppress a finding

Check the rule ID is spelled exactly (`GD004`, not `gd004`): `# ogk-ignore: GD004 (CLI output)`.
Anything after the rule IDs is treated as the reason. Also note that only the
script rules (GD001–GD006, ARCH001, ARCH002 in scripts) can be suppressed. See
[validation-rules.md](validation-rules.md#suppressing-a-finding-with--ogk-ignore-comments).

## The game uses my real save while testing

Pass `--ogk-save-path=` after `--` so the autoload uses another file:

```bash
godot --path . -- --ogk-save-path=user://scratch_save.json
```

`ogk test` and `ogk benchmark` already do this for you. To reset FOLDBACK (high scores, achievements,
tutorial), delete `ogk_save.json` from Godot's user data folder. In the editor, use
**Project → Open User Data Folder**.

## `ogk ai` refuses to run

| Message | Meaning |
|---|---|
| `$OPENAI_API_KEY is not set` | expected without a key. Everything else works. Use `--dry-run` to see the prompt |
| `request could cost up to $..., above per_request_max_usd` | the worst-case estimate is over your limit. Shorten the question, lower `--max-output-tokens`, or raise the limit in `.ogk/ai.json` |
| `monthly budget $... would be exceeded` | the ledger in `.ogk/ai_usage.jsonl` says you have spent your monthly budget |
| `no pricing for model '...'` | add the model's prices under `pricing` in `.ogk/ai.json` |
| `... looks like it contains an API key` | remove the key from `.ogk/ai.json`. Keys only come from the environment |

See [ai-integration.md](ai-integration.md).

## Still stuck?

1. `ogk doctor` and `ogk validate --godot`.
2. `ogk test --reimport`.
3. For gameplay bugs, note the seed from the results screen and replay it:
   `godot --path . res://examples/foldback/scenes/game.tscn -- --seed=N`.
4. Open an issue with the output of those commands, your OS and your Godot version.
