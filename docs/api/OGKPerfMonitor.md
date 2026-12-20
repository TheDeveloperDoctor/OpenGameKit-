# OGKPerfMonitor

*extends RefCounted* · source: [`addons/opengamekit/debug/perf_monitor.gd`](../../addons/opengamekit/debug/perf_monitor.gd)

Frame-time sample collector producing percentile summaries.

Averages hide stutter; p95/p99 frame times are what players feel. Samples are
kept in a fixed ring buffer, so collecting is O(1) and allocation-free.

## Methods

### `func add_sample(frame_ms: float) -> void`

Records one frame duration in milliseconds.

### `func sample_count() -> int`

### `func reset() -> void`

### `func summary() -> Dictionary`

{count, avg_ms, p50_ms, p95_ms, p99_ms, max_ms, avg_fps}. O(n log n).

### `static func engine_snapshot() -> Dictionary`

Engine counters useful in reports: FPS, node/object counts, draw calls, memory.
