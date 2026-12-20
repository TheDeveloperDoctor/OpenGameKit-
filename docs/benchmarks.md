# Benchmarks

`ogk benchmark` measures how much **CPU time** FOLDBACK and some core framework systems use. It runs
headless, so it can run in CI and on machines without a GPU. That also limits what the numbers
mean, so read the [limits](#what-these-numbers-do-not-tell-you) before you quote them.

```bash
ogk benchmark                                   # 1800 frames, seed 7
ogk benchmark --compare benchmarks/results/20261220-050731.json
ogk benchmark --save                            # keep this run under benchmarks/results/
```

## Method

The scene is `benchmarks/foldback_benchmark.tscn` (script `benchmarks/foldback_benchmark.gd`). It
runs with `--ogk-save-path=user://ogk_test_save.json`, so your save is safe.

**1. Game scene.** The benchmark instances the real `game.tscn`, starts a run with the given seed and
lets `FoldbackAutopilot` play. Each frame it does `pilot.think(sim)` followed by
`game._process(1/60)`. It records how long that took in microseconds, then waits for the next engine
frame. A death triggers an instant `restart()`. `OGKPerfMonitor` turns the samples into avg, p50,
p95, p99 and max. The benchmark also records the peak node count, the rows travelled and the number
of autopilot deaths. The timed part covers game logic and view updates (sim, world sync, HUD), but
**not drawing**. Godot does that later in the frame, and does nothing at all in headless mode.

**2. Micro-benchmarks** (pure logic, timed in one loop each):

| Name | What is repeated |
|---|---|
| `panel_generation` | `FoldbackPanelGenerator.generate()` 2000 times across difficulty levels |
| `sim_steps` | 7200 frames (2 minutes at 60 fps) of `FoldbackSim.update()` with the autopilot |
| `object_pool` | 20,000 `acquire()` + `release()` cycles on an `OGKObjectPool` |
| `save_store_roundtrip` | 50 × `save_data()` + `load_data()` of an `OGKSaveStore` with 200 keys |

The report also records the environment: Godot version, OS, CPU, core count, display driver,
rendering method and whether the build is a debug build.

## Recorded results

From `benchmarks/results/20261220-050731.json`:

| | |
|---|---|
| Machine | Intel Core i5-8350U @ 1.70 GHz laptop, 8 logical cores, Linux |
| Godot | 4.7.2-stable (official), **debug build**, `headless` display driver |
| Config | 1800 frames, seed 7, step 1/60 s |

**Game scene (CPU ms per simulated frame):**

| avg | p50 | p95 | p99 | max | peak nodes | rows travelled | autopilot deaths |
|---|---|---|---|---|---|---|---|
| 0.413 | 0.312 | 0.878 | 2.013 | 4.620 | 91 | 122 | 0 |

**Micro-benchmarks:**

| Benchmark | Time each | Rate |
|---|---|---|
| `panel_generation` | 214.6 µs | 4,659 panels/s |
| `sim_steps` | 28.1 µs | 35,595 frames/s |
| `object_pool` | 3.17 µs | 315,637 cycles/s |
| `save_store_roundtrip` (200 keys) | 2,139.6 µs | 467 round trips/s |

For scale: a 60 fps frame lasts 16.7 ms. On this laptop the game logic at p99 used about 2 ms of
that, and the median frame used about 0.3 ms.

### Run-to-run variation

A second run on the same laptop a few minutes later printed:

```text
Godot 4.7.2-stable (official) · Intel(R) Core(TM) i5-8350U CPU @ 1.70GHz (8 cores) · headless · debug=True
game scene, 1800 frames (CPU only, no GPU): avg 0.432 ms · p50 0.333 · p95 0.912 · p99 1.990 · max 5.408 · peak nodes 91
  object_pool                  3.75 µs each  (266,891 acquire_release_cycles/s)
  panel_generation           258.35 µs each  (3,871 panels/s)
  save_store_roundtrip      2075.40 µs each  (482 roundtrips_200_keys/s)
  sim_steps                   43.60 µs each  (22,933 frames/s)
```

The game-scene percentiles stayed within about 7 %. The micro-benchmarks moved by up to about 55 %
(`sim_steps`, 28.1 to 43.6 µs). A laptop's clock speed changes with temperature and power settings,
so treat single runs as rough.

## What these numbers do not tell you

- **CPU only, no GPU.** Headless Godot renders nothing. Draw calls, fill rate, shaders and
  presenting frames are not measured. On phones these often matter more than CPU time.
- **Not on-device FPS.** The machine is a desktop-class laptop CPU, not a phone. A low-end phone CPU
  can be several times slower, and we have not measured by how much.
- **Debug build.** `ogk benchmark` runs your normal Godot binary (the editor build), which is a
  debug build (`debug_build: true` in the report). Release exports are usually faster, but we have
  not measured them.
- **One machine, one seed.** The recorded results come from a single machine and seed 7.

Use these numbers to **compare versions of the code on the same machine**, for example to catch a
change that makes the game twice as expensive. Do not use them as a promise of performance on
players' devices.

## Comparing runs

`--compare` loads an earlier result and checks three metrics: `game_scene.p50_ms`, `p95_ms` and
`p99_ms`. If any of them is more than `--threshold` percent slower (default `15`), `ogk benchmark`
prints a line in this format and exits with code 1:

```text
REGRESSION game_scene.<metric>: <baseline> → <current> ms (+<change>%)
```

Micro-benchmarks are reported but not compared.

A workflow that copes with noise:

```bash
ogk benchmark --save                       # on the main branch: store a baseline
# ...make your change...
ogk benchmark --compare benchmarks/results/<baseline>.json --threshold 25
```

Run on the same machine, plugged in, with other heavy programs closed. If a regression appears, run
again before you believe it. `--json` prints `{"report": ..., "regressions": [...]}` for scripts.
To get an AI reading of a report, use `ogk ai perf .ogk/reports/benchmark.json` (optional, see
[ai-integration.md](ai-integration.md)).

## Measuring on a real phone

The honest number is the one from a real device. Godot has the tools for this:

1. **Turn on the overlay.** In FOLDBACK, open Settings and switch on **Show performance overlay**
   (the `show_fps` setting). On a keyboard, press **F3**. `OGKDebugOverlay` shows FPS, frame time,
   process time, draw calls, node count and static memory. It refreshes 4 times a second from a
   timer, so it barely affects what it measures.
2. **Remote debugging.** Connect an Android phone with USB debugging enabled. With a runnable Android
   preset set up (see [platforms.md](platforms.md#android)), use the editor's one-click deploy
   button. Godot's debugger then connects to the game on the phone.
3. **Profiler and monitors.** In the editor's **Debugger** panel, the **Profiler** tab shows time
   per function and the **Monitors** tab graphs FPS, draw calls, memory and node count while you play
   on the device.
4. **Test on the slowest phone you can find.** Play for at least 90 seconds, because difficulty keeps
   rising until about 80 s (see the [FOLDBACK README](../examples/foldback/README.md)). Watch p95
   frame time rather than average FPS.

Device results are not part of this repository yet. If you measure FOLDBACK on a phone, please share
the model, Godot version, export type (debug or release) and what the overlay showed.
