---
name: ogk-accessibility
description: Check and improve accessibility in OpenGameKit games - one-finger and keyboard play, 88 px touch targets, focus navigation, shapes-not-only-colour, reduced motion, haptics/volume/path-preview settings, readable text and localisation. Use when auditing a screen or mechanic for accessibility, or adding a feature that adds motion, colour coding, timing pressure or new input.
---

# OGK accessibility

## When to use
- Any new mechanic, effect, screen or control, before it ships.
- An explicit accessibility audit or bug ("can't play with a switch", "motion makes me sick", "can't tell spikes from gems").

## What already exists (reuse it)
| Need | Implementation |
|---|---|
| One-finger play | `OGKOneFingerInput` tracks only the first finger; FOLDBACK needs only taps (`game.json` `controls.scheme: "one_finger"`) |
| Keyboard / switch access | `keyboard_taps`: `ui_accept` emits a tap at screen centre; `FoldbackPauseMenu` resumes on `ui_cancel` |
| Focus navigation | `OGKUIKit.focus_first(root)`; the theme draws a 4 px accent focus ring (`OGKThemeFactory.build`) |
| Touch targets | `OGKThemeFactory.MIN_TOUCH_TARGET := 88`, applied by `OGKUIKit.button` and settings rows |
| Safe areas | `OGKSafeAreaContainer` |
| Reduced motion | setting `reduced_motion` → `OGK.reduced_motion()`; `FoldbackWorld.apply_reduced_motion` disables camera shake (`OGKCameraShake2D.shake_enabled`), shrinks bursts (`FoldbackFxLayer.reduced_motion`) and makes panel flips instant; `OGKUIKit.fade_in`/`pop` take a `reduced_motion` flag |
| Not colour alone | spikes are triangles, gems diamonds, arrows chevrons, shields rings (`game.json` `accessibility.shapes_not_only_colour`, drawn in `FoldbackPanelView._draw_cell`) |
| Readable rules | `FoldbackPathPreview` (dotted path, red X on death), toggle `path_preview` |
| Haptics / audio | settings `haptics`, `master_volume`, `sfx_volume`; use `OGK.haptic(ms)`, never `Input.vibrate_handheld` directly |
| Language | setting `locale` (auto + loaded locales) via `OGKLocale`; strings in `examples/foldback/i18n/strings.csv` (en, es, pt_BR) |
| Interruptions | auto-pause on `NOTIFICATION_APPLICATION_FOCUS_OUT`; instant retry |

## Workflow
1. List the new feature's inputs, motion, colours, timing pressure and text.
2. For each, check the table and use the existing mechanism. Add a new setting only if no existing one covers it: `OGK.settings.register(...)` in `FoldbackSetup.ensure()`, a label key in `strings.csv`, and `OGK.on_setting(...)` to apply it. It appears in `OGKSettingsPanel` automatically.
3. Update `game.json` `accessibility` if you add or change a capability.
4. Verify keyboard-only, one-finger and reduced-motion paths (tests plus a manual pass).

## Implementation standards
- Every action reachable with one finger **and** with `ui_accept`/`ui_cancel`. No multi-touch, no precise drags, no holds as the only way to do something.
- Never encode meaning only in colour; pair it with shape, icon or text. Keep high-contrast palettes (`OGKThemeFactory.DEFAULT_PALETTE`, `FoldbackLayout.COLOR_*`).
- Every tween or shake checks reduced motion. Flashing effects must stay under 3 flashes per second.
- Body text at least the theme default (32 px in the 720×1280 viewport); FOLDBACK's smallest labels are 20-22 px for seed and footer. Labels autowrap (`OGKUIKit.label` sets `AUTOWRAP_WORD_SMART`), so translations can be longer.
- No time-limited UI decisions. Debounces are fine (`FoldbackResults.INPUT_GUARD_SECONDS`); countdowns that force a choice are not.
- Pause is always available: HUD pause button, `ui_cancel` in the pause menu, and auto-pause on focus loss.

## Validation
```bash
python3 scripts/ogk.py test --filter test_one_finger_input   # touch, release mode, swipe, keyboard paths
python3 scripts/ogk.py test --filter test_game_scene         # tap flow, pause/resume, retry
python3 scripts/ogk.py test --filter test_settings
python3 scripts/ogk.py validate
godot --path .     # manual: play with keyboard only (Enter/Space = ui_accept, Esc = ui_cancel), then with reduced motion on
```

## Examples
Reduced motion applied in one place for the whole world (`examples/foldback/scripts/view/foldback_world.gd`):
```gdscript
func apply_reduced_motion(value: bool) -> void:
	camera.shake_enabled = not value
	_fx.reduced_motion = value
	for view: FoldbackPanelView in _views.values():
		view.reduced_motion = value
```
Keyboard maps to the same tap (`addons/opengamekit/input/one_finger_input.gd`):
```gdscript
elif keyboard_taps and event.is_action_pressed("ui_accept") and not event.is_echo():
	var centre := get_viewport().get_visible_rect().size * 0.5
	pressed.emit(centre)
	tapped.emit(centre)
```

## Completion criteria
- [ ] Feature playable with one finger and with keyboard alone; focus visible and set on open.
- [ ] Targets ≥ 88 px inside safe areas; meaning never relies on colour alone.
- [ ] All motion respects `reduced_motion`; no forced timed decisions.
- [ ] New strings exist in all `strings.csv` locales; `game.json` `accessibility` updated if needed.
- [ ] `ogk validate` 0 errors, `ogk test` passes; manual keyboard and reduced-motion pass reported honestly (or marked not done).
