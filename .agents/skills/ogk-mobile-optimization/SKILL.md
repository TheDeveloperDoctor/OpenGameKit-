---
name: ogk-mobile-optimization
description: Apply OpenGameKit's mobile constraints when writing or changing runtime code - GL Compatibility renderer, 720x1280 portrait viewport, low draw calls, redraw-on-change, object pooling, process-only-while-needed, safe areas, input latency, app pause and save flushing. Use when building or reviewing gameplay/visual code for phones and low-end Android or Web; for measuring, use ogk-performance-profiling instead.
---

# OGK mobile optimization

## When to use
- Adding visuals, effects, spawned objects, per-frame logic or new screens.
- Reviewing code for frame hitches, battery drain or Web/low-end Android problems.
- Measuring first? Use `$ogk-performance-profiling`, then return here to apply fixes.

## Project facts (from `project.godot` and `export_presets.cfg`)
- Renderer: `gl_compatibility` for desktop and mobile. No Forward+/Mobile-only features (no compute shaders; keep shaders simple).
- Viewport 720×1280, `stretch/mode="canvas_items"`, `aspect="expand"`, portrait (`window/handheld/orientation=1`).
- `textures/vram_compression/import_etc2_astc=true`. The Web preset enables VRAM compression for desktop and mobile.
- Web preset: `variant/thread_support=false` (single-threaded). Android preset: `arm64-v8a` + `armeabi-v7a`, immersive mode.
- Physics ticks 60. FOLDBACK uses no physics bodies; the sim steps rows from `delta`.

## Workflow
1. Identify what runs every frame. In FOLDBACK only `game.gd` `_process` → `fsm.update` → `sim.update` + `_world.sync()` + HUD combo bar should.
2. For each new per-frame cost, ask whether it can be event-driven (signal), periodic (`Timer`), or enabled only while active (`set_process`).
3. Replace runtime `instantiate()`/`new()` of frequent nodes with an `OGKObjectPool`.
4. Draw with `_draw()` primitives or compressed textures; call `queue_redraw()` only when state changes.
5. Benchmark before and after (see Validation) and test on a real device for anything GPU-bound.

## Implementation standards
- **Redraw on change:** `FoldbackPanelView` redraws on `setup`/`set_active`/`refresh`. `FoldbackPathPreview.show_path` runs on step/fold events, not per frame. `FoldbackTrackView` draws once and snaps `position.y` to whole rows.
- **Mirror by transform, not redraw:** a fold flips `scale.x` with a tween; the panel's draw list is reused.
- **Pools:** `OGKObjectPool.new(factory, parent, prewarm, max_pool_size)`. Pooled nodes reset in `on_pool_acquire()`/`on_pool_release()`. FOLDBACK pools panel views (6 prewarmed, max 24), `CPUParticles2D` bursts (6/16) and popup labels (4/12).
- **Process only while needed:** `OGKOneFingerInput` enables `_process` only while a finger is down. `OGKCameraShake2D` only while trauma > 0. `OGKDebugOverlay` refreshes from a 0.25 s `Timer`.
- **Bounded audio:** `OGKAudioManager` has a fixed voice pool (`voice_count = 8`) that reuses the oldest voice. Effects are generated once by `OGKSfxSynth` at setup.
- **Hitch safety:** `game.gd` clamps `delta` to `MAX_FRAME_DELTA := 0.05` so a stall cannot skip rows unseen.
- **Input latency:** `OGKOneFingerInput.tap_on_press = true` fires on touch-down. Keep it for arcade actions.
- **Lifecycle:** `OGK` flushes the save on `NOTIFICATION_APPLICATION_PAUSED` and window close. `game.gd` pauses on `NOTIFICATION_APPLICATION_FOCUS_OUT`.
- **Safe areas and touch:** wrap HUD/overlays in `OGKSafeAreaContainer`; targets ≥ `OGKThemeFactory.MIN_TOUCH_TARGET` (88 px).
- **Haptics:** `OGK.haptic(ms)` respects the `haptics` setting; `OGKPlatform.vibrate` no-ops off mobile/Web.
- Branch on `OGKPlatform.is_mobile()`/`is_web()`/`is_touch_primary()`, never on OS name strings.

## Validation
```bash
python3 scripts/ogk.py benchmark --save                                  # stores benchmarks/results/<timestamp>.json
python3 scripts/ogk.py benchmark --compare benchmarks/results/20261220-050731.json   # fails if p50/p95/p99 regress >15%
python3 scripts/ogk.py validate && python3 scripts/ogk.py test
python3 scripts/ogk.py build Web     # needs export templates; check size printed at the end
```
Headless benchmarks measure CPU only. For draw calls and on-device FPS, run a build on a phone with the debug overlay on (F3 or the `show_fps` setting).

## Examples
Pool instead of instancing (`examples/foldback/scripts/view/foldback_world.gd`):
```gdscript
_panel_pool = OGKObjectPool.new(func() -> Node: return FoldbackPanelView.new(), _panels, 6, 24)
```
Processing only while active (`addons/opengamekit/camera/camera_shake_2d.gd`):
```gdscript
func add_trauma(amount: float) -> void:
	if not shake_enabled or amount <= 0.0:
		return
	trauma = minf(trauma + amount, 1.0)
	set_process(true)
```

## Completion criteria
- [ ] No new unconditional per-frame work, per-frame `queue_redraw()`, or mid-run instancing of frequent nodes.
- [ ] Visuals work under GL Compatibility; textures, if any, import with VRAM compression.
- [ ] UI respects safe areas and 88 px targets.
- [ ] `ogk benchmark --compare <baseline>` shows no regression (or the regression is explained); `ogk validate` and `ogk test` pass.
- [ ] Anything GPU- or device-dependent is flagged as "not verified on device" unless it was.
