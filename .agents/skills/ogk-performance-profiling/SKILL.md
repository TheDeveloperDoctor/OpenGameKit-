---
name: ogk-performance-profiling
description: Measure and interpret OpenGameKit performance - `ogk benchmark` (headless, CPU-only frame times and micro-benchmarks), baselines in benchmarks/results/*.json with --compare regression checks, OGKPerfMonitor percentiles, the OGKDebugOverlay (F3 / show_fps) and the Godot profiler. Use when asked "is it fast enough", to check a change for regressions, or before optimising; not for applying mobile patterns (see ogk-mobile-optimization).
---

# OGK performance profiling

## When to use
- Before and after a change that touches per-frame code, generation, pooling or saving.
- Someone asks for FPS, frame-time or memory numbers, or claims a speed-up.
- Investigating stutter on a device.

## What the tools measure
| Tool | Measures | Cannot tell you |
|---|---|---|
| `ogk benchmark` (`benchmarks/foldback_benchmark.tscn`) | CPU ms per simulated frame of the real game scene played by `FoldbackAutopilot` (fixed 1/60 s step, default 1800 frames, seed 7), plus micro-benchmarks: `panel_generation`, `sim_steps`, `object_pool`, `save_store_roundtrip` | GPU/fill-rate cost, draw-call cost, on-device FPS, thermals and throttling, Web/WASM speed, release-build speed (results so far are debug builds) |
| `OGKPerfMonitor` | p50/p95/p99/max/avg of frame samples you feed it (ring buffer, O(1) add, `summary()` O(n log n)); `engine_snapshot()` reads Godot `Performance` monitors | anything you don't sample |
| `OGKDebugOverlay` (`OGK.debug_overlay`) | live FPS, process ms, draw calls, node count, static memory; refresh every 0.25 s | per-function cost; numbers are only as real as the device it runs on |
| Godot editor profiler / monitors (Debugger panel, also over remote debug to a phone) | per-function script time, frame breakdown, video memory | not scriptable from `ogk`; manual only |

Toggle the overlay with **F3** (`OGKDebugOverlay.TOGGLE_KEY`) or the **Show FPS** setting (`show_fps`, applied in `OGK._apply_setting`).

## Workflow
1. Pick a baseline: the newest `benchmarks/results/*.json` recorded on the same machine. Compare only like with like: same CPU (`environment.cpu`), same Godot version, `debug_build`, frames and seed.
2. Run `python3 scripts/ogk.py benchmark --compare <baseline.json>`. It exits 1 when `game_scene.p50_ms`, `p95_ms` or `p99_ms` is slower than the baseline by more than `--threshold` (default 15%).
3. Run it at least twice. `docs/benchmarks.md` records a second run on the same laptop: game-scene percentiles moved about 7%, but micro-benchmarks moved up to about 55% (`sim_steps` 28.1 → 43.6 µs). Don't call a micro change below that noise level a win or a regression.
4. For a hotspot, read the micro-benchmark `us_each` values, or wrap the suspect code with `Time.get_ticks_usec()` into an `OGKPerfMonitor` inside a test or the benchmark scene.
5. For rendering and device questions, export (`ogk build Web` or `Android`), run on the target with the overlay on, and use the Godot profiler over remote debug.
6. Save a new baseline (`--save`) only for intended changes, and say why in `CHANGELOG.md`.

## Implementation standards
- Never invent or extrapolate numbers. Quote the JSON you produced, with its environment line, and label it "CPU-only, headless, debug build" when that's what it was.
- Percentiles, not averages, judge smoothness. 60 FPS means a 16.7 ms frame budget, and headless CPU time is only part of it.
- New per-system benchmarks belong in `benchmarks/foldback_benchmark.gd` `micro` and return the `_rate()` shape (`unit`, `count`, `total_ms`, `per_second`, `us_each`).
- Leave the overlay off by default (`show_fps` defaults to false).

## Validation
```bash
python3 scripts/ogk.py benchmark                                   # prints env, game_scene percentiles, micro results
python3 scripts/ogk.py benchmark --compare benchmarks/results/20261220-050731.json
python3 scripts/ogk.py benchmark --frames 3600 --seed 7 --json     # longer run, machine-readable
python3 scripts/ogk.py benchmark --save                            # writes benchmarks/results/<YYYYmmdd-HHMMSS>.json
python3 scripts/ogk.py test --filter test_perf_monitor
```
The last report is also written to `.ogk/reports/benchmark.json`. Optional: `python3 scripts/ogk.py ai perf .ogk/reports/benchmark.json` (needs `OPENAI_API_KEY`).

## Examples
Recorded baseline `benchmarks/results/20261220-050731.json`: Godot 4.7.2, Intel i5-8350U (`cores: 8` as reported by `OS.get_processor_count()`), headless, `debug_build: true`, 1800 frames, seed 7.
- `game_scene`: avg 0.413 ms, p50 0.312, p95 0.878, p99 2.013, max 4.620 ms; peak 91 nodes; 122 rows; 0 autopilot deaths.
- `micro`: panel generation 214.6 µs/panel, sim step 28.1 µs/frame, pool acquire+release 3.17 µs, save round trip (200 keys) 2139.6 µs.

This shows FOLDBACK's game logic is cheap on that laptop CPU. It does not show 60 FPS on a phone.

Sampling pattern (`benchmarks/foldback_benchmark.gd`):
```gdscript
var perf := OGKPerfMonitor.new(_frames)
for i in _frames:
	var start := Time.get_ticks_usec()
	pilot.think(sim)
	game.call("_process", DT)
	perf.add_sample((Time.get_ticks_usec() - start) / 1000.0)
var result := perf.summary()
result.erase("avg_fps")  # meaningless without rendering; report CPU ms only
```

## Completion criteria
- [ ] Before/after numbers come from real runs on the same machine and configuration, quoted with their environment.
- [ ] `ogk benchmark --compare <baseline>` reports no regression, or the regression is explained and accepted.
- [ ] Claims about GPU, device FPS or thermals are backed by on-device measurement or explicitly marked unverified.
- [ ] Any new baseline file is intentional and mentioned in `CHANGELOG.md`.
