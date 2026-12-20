---
name: ogk-gdscript
description: Write or review GDScript to OpenGameKit conventions - static typing (GD001-GD003), OGK/Foldback naming, ## doc comments that feed `ogk docs`, no print in framework code, 300-line files, ogk-ignore suppressions and per-frame discipline. Use whenever creating or editing .gd files in this repo.
---

# OGK GDScript conventions

## When to use
Any new or edited `.gd` file under `addons/`, `examples/`, `tests/` or `benchmarks/` (the `validate.roots` in `ogk.json`), or when `ogk validate` reports a GD* rule.

## Workflow
1. Read the file and its callers. `ogk context` lists each class's public API.
2. Write typed code that follows the standards below.
3. Run `ogk validate` (fast, static) and then `ogk validate --godot` when you add a `class_name` or change signatures. That one compiles every script with the real parser.
4. If you edited `##` comments in `addons/opengamekit`, run `python3 scripts/ogk.py docs` and commit the regenerated `docs/api/`. Never hand-edit `docs/api/`.

## Implementation standards
Each rule ID, with examples and fixes, is explained in `docs/validation-rules.md`.
- **Typing (errors):** every func has a return type, `-> void` included (GD001). Every parameter is typed (GD002). Every member var is typed or uses `:=` (GD003). Use `:=` only when the type is obvious from the right-hand side. Engine callbacks are not exempt: write `func _ready() -> void:` too.
- Project warnings `untyped_declaration`, `unsafe_property_access` and `unsafe_method_access` are enabled in `project.godot`. Cast explicitly: `(load(path) as PackedScene).instantiate()`.
- **Naming:** framework classes `OGK*`, game classes `<Game>*` (`Foldback*`). `class_name` must be unique (ARCH003). StringName literals for ids and events: `&"playing"`, `&"foldback.fold"`.
- **Docs:** `##` on every public class, method and exported var. BBCode understood by `ogk docs`: `[code]`, `[param x]`, `[member x]`, `[method x]`, `[constant X]`, `[signal x]`, `[ClassName]`, `[codeblock]...[/codeblock]`, `[br]`. State complexity for non-trivial algorithms (see `FoldbackPanelGenerator`, `OGKPerfMonitor.summary`).
- **Output:** no `print()` in framework code (GD004, warning). Use `push_warning`/`push_error` and return an `Error` or `bool` instead of swallowing failures (`OGKSaveStore.save_data() -> Error`).
- **Size:** at most 300 lines per file (GD005, `validate.max_file_lines`). Split by responsibility. `foldback_sim.gd` is the largest script, at about 250 lines.
- **TODO/FIXME** need an issue link such as `# TODO(#42): ...` (GD006).
- **Suppression:** `# ogk-ignore: RULE (reason)` on the offending line. On lines 1-3 it covers the whole file. Always give the reason.
- **Enums/constants of another script:** alias via preload, e.g. `const P := preload("res://examples/foldback/scripts/sim/foldback_panel.gd")`, then `P.HAZARD`, `P.LANES`.
- **Per-frame work:** prefer signals and timers. Enable `_process` only while needed (`set_process(true)` in `OGKCameraShake2D.add_trauma`, `set_process(false)` when trauma reaches 0). Redraw with `queue_redraw()` on change only.
- Use typed collections (`Array[FoldbackPanel]`, `Array[Control]`) and typed signal parameters.
- Dispatch with lookup maps instead of long `if/elif` chains, e.g. `OGKSfxSynth._wave_fns` and `FoldbackFxLayer.BURSTS`.

## Validation
```bash
python3 scripts/ogk.py validate                 # GD001-GD006, ARCH*, PROJ*, SPEC*
python3 scripts/ogk.py validate --json          # machine-readable findings (rule, severity, message, file, line, hint)
python3 scripts/ogk.py validate --godot         # adds GODOT001 compile errors
python3 scripts/ogk.py validate --strict        # warnings fail too
python3 scripts/ogk.py docs --check
python3 scripts/ogk.py test
```
If a fresh `class_name` is "not found" in tests, run `python3 scripts/ogk.py test --reimport` to rebuild Godot's class cache.

## Examples
Typed, documented public method with a guard clause (`addons/opengamekit/core/object_pool.gd`):
```gdscript
## Returns [param node] to the pool. Nodes beyond [member max_size] are freed.
func release(node: Node) -> void:
	var id := node.get_instance_id()
	if not _active.has(id):
		return
```
File-wide suppression with reason (`addons/opengamekit/testing/test_runner.gd`, line 2):
```gdscript
# ogk-ignore: GD004 (prints test results to stdout by design)
```
Line-level suppression (`benchmarks/foldback_benchmark.gd`): `print(text)  # ogk-ignore: GD004`.

## Completion criteria
- [ ] `ogk validate` reports 0 errors. New warnings are fixed or suppressed with a reason.
- [ ] Public API has `##` docs; `ogk docs --check` passes if framework docs changed.
- [ ] No untyped declarations, no global `randf()` in rules, no per-frame redraws.
- [ ] Files are 300 lines or fewer; `ogk test` passes.
