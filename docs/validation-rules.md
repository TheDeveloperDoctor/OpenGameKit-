# Validation rules

`ogk validate` reports findings with stable rule IDs, so humans and AI agents can look them up here.
The rules are implemented in `tools/ogk_cli/ogk/commands/validate.py`.

```text
[ERROR] GD002 game/bad.gd:7: parameter 'x' of go() is untyped
    hint: use `name: Type` or `name := default`
ogk validate: 1 error, 0 warnings, 0 infos
```

Errors make `ogk validate` exit 1. Warnings only do that with `--strict`.

## What gets scanned

- `.gd` files and scenes under the folders in `ogk.json` → `validate.roots`.
- Hidden folders (names starting with `.`) and folders that contain a `.gdignore` file are skipped.
- Files that match a glob in `validate.ignore` are skipped (for example `"addons/thirdparty/*"`).
- The GD rules look at **top-level** declarations only: class members and functions. Local
  variables, inner classes and lambdas are not checked by `ogk`. Godot's own
  `untyped_declaration` warning (turned on in `project.godot`) covers locals in the editor.
- The scanner uses regular expressions and is not a full parser. `ogk validate --godot` asks Godot
  itself (rule GODOT001).

## Summary

| ID | Severity | Checks |
|---|---|---|
| [GD001](#gd001-function-without-return-type) | error | function without a return type |
| [GD002](#gd002-untyped-parameter) | error | untyped function parameter |
| [GD003](#gd003-untyped-member-variable) | error | untyped member variable |
| [GD004](#gd004-print-in-framework-code) | warning | `print()` in framework code |
| [GD005](#gd005-file-too-long) | warning | file longer than `max_file_lines` |
| [GD006](#gd006-todo-without-an-issue-link) | warning | TODO/FIXME without an issue link |
| [ARCH001](#arch001-framework-depends-on-game-code) | error | framework depends on game code |
| [ARCH002](#arch002-missing-res-reference) | error | `res://` reference to a missing file |
| [ARCH003](#arch003-duplicate-class_name) | error | the same `class_name` declared twice |
| [PROJ001](#proj001-missing-main-scene) | error | `run/main_scene` does not exist |
| [PROJ002](#proj002-missing-autoload-script) | error | an autoload points to a missing file |
| [SPEC001](#spec001-spec-schema-violation) | error | spec JSON invalid or breaks the schema |
| [SPEC002](#spec002-spec-references-a-missing-file) | error | spec names a file that does not exist |
| [SPEC003](#spec003-spec-names-an-unknown-class) | error | `systems_used` names an unknown class |
| [SPEC004](#spec004-tuning-parameter-source-unknown) | error | a parameter's `source` is not a real `Class.member` |
| [GODOT001](#godot001-godot-failed-to-compile-a-script) | error | Godot could not compile a script (`--godot` only) |

## Typing and style

### GD001: function without return type

**Checks:** every top-level `func` declares `-> Type`. This includes engine callbacks such as
`_ready()` and `_process()`.
**Why:** typed code catches mistakes at parse time, runs faster in Godot 4, and tells an AI agent
exactly what a function returns.
**Fix:** add `-> void` or the real type: `func speed() -> float:`.

### GD002: untyped parameter

**Checks:** every parameter has a type (`delta: float`) or an inferred default (`count := 1`).
**Why:** same reasons as GD001. Untyped parameters hide bugs where the wrong value type is passed.
**Fix:** `func hit(amount: int = 1) -> void:`.

### GD003: untyped member variable

**Checks:** every top-level `var` has a type (`var score: int = 0`) or uses `:=`
(`var rng := RandomNumberGenerator.new()`).
**Fix:** add the type. Use `:=` only when the type is obvious from the right-hand side.

### GD004: print() in framework code

**Checks:** lines in `framework_root` (default `addons/opengamekit`) that start with `print(`,
`print_rich(` or `printraw(`.
**Why:** framework code runs inside other people's games. It should report problems through
Godot's warning and error channels, which show up in the debugger.
**Fix:** use `push_warning()` or `push_error()`. Tools that print to stdout on purpose (the test
runner and the script checker) carry `# ogk-ignore: GD004 (reason)`.

### GD005: file too long

**Checks:** the number of lines against `validate.max_file_lines` (default 300).
**Why:** long files are harder for people and agents to change safely.
**Fix:** split the file by responsibility, as FOLDBACK does with `FoldbackSim`, `FoldbackPanel` and
`FoldbackPanelGenerator`.

### GD006: TODO without an issue link

**Checks:** comments containing `TODO` or `FIXME` that are not followed by a URL or an issue number
like `#42`.
**Fix:** `# TODO(#42): handle rotation`, or delete the comment.

## Architecture

### ARCH001: framework depends on game code

**Checks:** inside `framework_root`, two things are flagged:

1. any `res://` string that points outside the framework
2. any use of a `class_name` that is declared outside the framework (comments are ignored)

**Why:** the framework must stay reusable. `ogk init` copies `addons/opengamekit` into new
projects unchanged. A reference to `res://examples/...` or to `FoldbackSim` would break them.
**Fix:** invert the dependency. Emit a signal or an `OGK.events` event, accept a `Callable`, or take
a resource or config value. See [architecture.md](architecture.md#the-framework-never-references-game-code-arch001).
The one deliberate exception is the test runner's default folder, which is a project convention:

```gdscript
const DEFAULT_DIR := "res://tests/godot"  # ogk-ignore: ARCH001 (project convention, override with --dir)
```

### ARCH002: missing res:// reference

**Checks:** quoted `res://` paths in scripts (outside comments), and `ext_resource` paths in scenes,
that do not exist on disk. Script paths containing `%` or `{` are skipped, because they are
format strings.
**Fix:** correct the path, or restore the file. If you moved a file in your file manager instead of
the Godot editor, update its references by hand.

### ARCH003: duplicate class_name

**Checks:** two scanned scripts that declare the same `class_name`.
**Why:** Godot allows only one global class per name. The second one fails to register.
**Fix:** rename one. Use the prefixes from AGENTS.md: `OGK…` for the framework, `<Game>…` for game
code.

## Project

### PROJ001: missing main scene

**Checks:** `application/run/main_scene` in `project.godot` exists. `uid://` values are not checked.
**Fix:** point it at a real scene (Project Settings → Application → Run → Main Scene).

### PROJ002: missing autoload script

**Checks:** each `res://` entry in `[autoload]` exists. For OpenGameKit this is
`OGK="*res://addons/opengamekit/core/ogk.gd"`.
**Fix:** restore the file or fix the path. If you copied the addon by hand, enable the plugin
(Project Settings → Plugins). Its `_enable_plugin()` registers the `OGK` autoload.

## Design specs

These rules check the specs listed in `ogk.json` → `games[].spec` and their `mechanics`. They only
run when `addons/opengamekit/schemas/` exists. The format is explained in
[design-specs.md](design-specs.md).

### SPEC001: spec schema violation

**Checks:** the file is valid JSON and matches `game_spec.schema.json` or
`mechanic_spec.schema.json`. Messages name the JSON path, for example
`$.trigger.input: 'double_tap' is not one of [...]` or `$: missing required 'rules'`. The validator
supports a subset of JSON Schema: `type`, `required`, `properties`, `additionalProperties: false`,
`items`, `enum`, `minimum`, `maximum`, `minLength`, `minItems` and `pattern`.
**Fix:** follow the message. Unknown top-level keys are rejected, except `$schema`.

### SPEC002: spec references a missing file

**Checks:** the game spec named in `ogk.json`, every file in `mechanics`, and every path in
`implementation`, `tests`, `scenes` and `tuning`.
**Fix:** create the file or correct the path. Paths in `implementation`, `tests` and `tuning` use
`res://`. Paths in `mechanics` are relative to the game spec.

### SPEC003: spec names an unknown class

**Checks:** every name in the game spec's `systems_used` is a `class_name` found in the scanned
scripts.
**Fix:** correct the spelling, or remove systems the game no longer uses. This keeps the "framework
systems used" list honest.

### SPEC004: tuning parameter source unknown

**Checks:** each mechanic parameter's `source` (`"Class.member"`) names an existing class with a
top-level `var` of that name.
**Why:** balance changes stay traceable from the design document to the exact number in code.
**Fix:** point `source` at the real field, for example `"FoldbackTuning.combo_timeout"`, or add the
field.

## Godot

### GODOT001: Godot failed to compile a script

**Checks:** only with `ogk validate --godot`. It runs
`addons/opengamekit/testing/script_checker.tscn` headless, which loads every script under the roots,
and collects `SCRIPT ERROR` lines plus scripts that could not be instantiated. Real example:

```text
[ERROR] GODOT001 res://game/bad.gd: script failed to compile
[ERROR] GODOT001 res://game/bad.gd:9: Parse Error: Cannot infer the type of "v" variable because the value doesn't have a set type.
```

**Fix:** read Godot's message. For "Cannot infer the type", see
[troubleshooting.md](troubleshooting.md#cannot-infer-the-type-parse-errors).

## Suppressing a finding with `# ogk-ignore:` comments

Put the comment on the line that has the finding:

```gdscript
func _on_any(payload) -> void:  # ogk-ignore: GD002 (signal passes different payload types)
```

On **lines 1 to 3**, a comment-only line applies to the **whole file**:

```gdscript
extends Node
# ogk-ignore: GD004 (prints its summary to stdout by design)
```

Several rules can be listed, separated by commas: `# ogk-ignore: GD003, GD006 (prototype, typed in #12)`.

Rule IDs are uppercase letters followed by digits (`GD004`); everything after the list is the
reason. `# ogk-ignore: GD004 intentional output` and `# ogk-ignore: GD004 (intentional output)` both
work. Always give a reason so reviewers know why the rule is suppressed.

`# ogk-ignore:` works for the script rules GD001–GD006, ARCH001 and ARCH002 (script paths only).
ARCH002 for scenes, ARCH003, PROJ, SPEC and GODOT001 cannot be suppressed this way. Fix them, or
exclude whole files with `validate.ignore` in `ogk.json`.
