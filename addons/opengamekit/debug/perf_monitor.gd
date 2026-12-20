class_name OGKPerfMonitor
extends RefCounted
## Frame-time sample collector producing percentile summaries.
##
## Averages hide stutter; p95/p99 frame times are what players feel. Samples are
## kept in a fixed ring buffer, so collecting is O(1) and allocation-free.

var capacity: int

var _samples := PackedFloat32Array()
var _cursor: int = 0
var _count: int = 0


func _init(max_samples: int = 3600) -> void:
	assert(max_samples > 0, "capacity must be positive")
	capacity = max_samples
	_samples.resize(capacity)


## Records one frame duration in milliseconds.
func add_sample(frame_ms: float) -> void:
	_samples[_cursor] = frame_ms
	_cursor = (_cursor + 1) % capacity
	_count = mini(_count + 1, capacity)


func sample_count() -> int:
	return _count


func reset() -> void:
	_cursor = 0
	_count = 0


## {count, avg_ms, p50_ms, p95_ms, p99_ms, max_ms, avg_fps}. O(n log n).
func summary() -> Dictionary:
	if _count == 0:
		return {"count": 0, "avg_ms": 0.0, "p50_ms": 0.0, "p95_ms": 0.0, "p99_ms": 0.0, "max_ms": 0.0, "avg_fps": 0.0}
	var sorted := _samples.slice(0, _count)
	sorted.sort()
	var total := 0.0
	for value in sorted:
		total += value
	var avg := total / _count
	return {
		"count": _count,
		"avg_ms": avg,
		"p50_ms": _percentile(sorted, 0.50),
		"p95_ms": _percentile(sorted, 0.95),
		"p99_ms": _percentile(sorted, 0.99),
		"max_ms": sorted[_count - 1],
		"avg_fps": 1000.0 / avg if avg > 0.0 else 0.0,
	}


## Engine counters useful in reports: FPS, node/object counts, draw calls, memory.
static func engine_snapshot() -> Dictionary:
	return {
		"fps": Performance.get_monitor(Performance.TIME_FPS),
		"process_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		"objects": Performance.get_monitor(Performance.OBJECT_COUNT),
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"static_memory_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
	}


static func _percentile(sorted: PackedFloat32Array, fraction: float) -> float:
	var index := clampi(ceili(fraction * sorted.size()) - 1, 0, sorted.size() - 1)
	return sorted[index]
