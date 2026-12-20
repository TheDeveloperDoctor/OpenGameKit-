---
name: ogk-ui-ux
description: Build or change menus, HUD, overlays and settings screens in OpenGameKit with the framework UI kit (OGKThemeFactory, OGKUIKit, OGKSafeAreaContainer, OGKSettingsPanel), FOLDBACK's overlay base class, translation keys in strings.csv, and input pass-through rules. Use for any Control/CanvasLayer UI work; for accessibility audits use ogk-accessibility.
---

# OGK UI and UX

## When to use
- New screen, overlay, HUD element, settings entry or player-facing text.
- UI taps leak into gameplay (or the reverse), focus is lost, or a layout breaks on a notched phone.

## Workflow
1. Read the closest existing UI: `examples/foldback/scripts/ui/overlay_screen.gd` (base), `results_screen.gd`, `pause_menu.gd`, `hud.gd`, `scripts/menu.gd`.
2. Build controls in code with `OGKUIKit`: `button(text, on_pressed)`, `label(text, font_size, color)`, `centered_column(children)`. Apply the shared theme with `root.theme = FoldbackSetup.theme()` (built by `OGKThemeFactory.build()`).
3. Full-screen overlay: subclass `FoldbackOverlay`, return controls from `_build() -> Array[Control]`, and call `open()`/`close()`. You get the dim background, safe area, fade-in and initial focus.
4. Text: pass translation keys (`"RESULTS_RETRY"`). Add each key to `examples/foldback/i18n/strings.csv` (columns `keys,en,es,pt_BR`). Use `tr("KEY") % values` for formatted strings.
5. New player setting: `OGK.settings.register(&"key", default, {"label": "SETTINGS_KEY"})` in `FoldbackSetup.ensure()`, then react with `OGK.on_setting(&"key", callable)`. `OGKSettingsPanel` shows it automatically (bool → toggle, float with min/max → slider, `choices` → option button, `hidden` → omitted).
6. Verify the touch, keyboard and reduced-motion paths (see `$ogk-accessibility`).

## Implementation standards
- Touch targets are at least `OGKThemeFactory.MIN_TOUCH_TARGET` (88 px in the 720×1280 viewport). `OGKUIKit.button` applies it by default.
- Wrap screen content in `OGKSafeAreaContainer` (already done by `FoldbackOverlay` and `FoldbackHud`).
- **Input routing:** gameplay input uses `OGKOneFingerInput._unhandled_input`, so any Control with `MOUSE_FILTER_STOP` swallows the tap first. HUD containers use `MOUSE_FILTER_IGNORE` so taps reach the game. The tutorial overrides `_dim_mouse_filter()` to `MOUSE_FILTER_IGNORE` so the first tap starts the run.
- The HUD pause button uses `focus_mode = Control.FOCUS_NONE` so keyboard `ui_accept` folds instead of pressing pause.
- Call `OGKUIKit.focus_first(root)` when a menu opens. `FoldbackOverlay.open()` already does.
- Primary action first and focused: Retry on results. Restart is instant (`FoldbackResults.retry_requested` → `game.gd` `restart()`), with no loading screen.
- Protect against panic taps with a short debounce, not a wait. `FoldbackResults.INPUT_GUARD_SECONDS := 0.35` disables buttons briefly.
- All tweens go through `OGKUIKit.fade_in`/`pop` with the `reduced_motion` flag, or check `OGK.reduced_motion()`.
- Overlays shown while paused need `process_mode = Node.PROCESS_MODE_ALWAYS` (set in `FoldbackOverlay._ready`).
- No texture assets for UI: the theme uses `StyleBoxFlat`. Colours come from `OGKThemeFactory.DEFAULT_PALETTE` or `FoldbackLayout.COLOR_*`.
- Flush persisted changes when a settings panel closes (`OGK.flush()` in `pause_menu.gd` `_close_settings`).

## Validation
```bash
python3 scripts/ogk.py validate
python3 scripts/ogk.py test --filter test_game_scene     # tap flow, pause/resume, results/retry, menu attract mode
python3 scripts/ogk.py test --filter test_settings
python3 scripts/ogk.py test
godot --path .                                            # manual: mouse, touch emulation, keyboard only
```
`ogk test` re-imports when `strings.csv` changed. Generated `*.translation` files are git-ignored.

## Examples
Overlay subclass (`examples/foldback/scripts/ui/results_screen.gd`):
```gdscript
func _build() -> Array[Control]:
	_score = OGKUIKit.label("0", 110)
	...
	var retry := OGKUIKit.button("RESULTS_RETRY", _on_retry)
	var menu := OGKUIKit.button("RESULTS_MENU", _on_menu)
	_buttons = [retry, menu]
	return [
		OGKUIKit.label("RESULTS_TITLE", 48, FoldbackLayout.COLOR_HAZARD), _score, _new_best, _stats, retry, menu, _seed
	]

func _on_retry() -> void:
	_click()
	retry_requested.emit()
```
Settings panel from definitions (`scripts/menu.gd`):
```gdscript
var panel := OGKSettingsPanel.new()
panel.setup(OGK.settings)
panel.closed.connect(_close_sub_panel)
```
Formatted translated text (`scripts/ui/hud.gd`): `_best.text = tr("HUD_BEST") % best`.

## Completion criteria
- [ ] Built from `OGKUIKit`/theme. Targets ≥ 88 px, inside a safe area, with initial focus set.
- [ ] Every visible string is a key present in `strings.csv` for en, es and pt_BR.
- [ ] Taps reach gameplay only where intended; keyboard `ui_accept`/`ui_cancel` paths work.
- [ ] Animations honour reduced motion; overlays work while paused.
- [ ] `ogk validate` 0 errors and `ogk test` passes (including `test_game_scene`).
