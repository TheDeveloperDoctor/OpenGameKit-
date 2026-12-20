extends OGKTestCase


func test_empty_summary_is_zero() -> void:
	var perf := OGKPerfMonitor.new(10)
	assert_eq(perf.summary()["count"], 0)


func test_percentiles() -> void:
	var perf := OGKPerfMonitor.new(100)
	for i in range(1, 101):
		perf.add_sample(float(i))
	var s := perf.summary()
	assert_eq(s["count"], 100)
	assert_near(s["avg_ms"], 50.5)
	assert_near(s["p50_ms"], 50.0)
	assert_near(s["p95_ms"], 95.0)
	assert_near(s["p99_ms"], 99.0)
	assert_near(s["max_ms"], 100.0)


func test_ring_buffer_keeps_latest_samples() -> void:
	var perf := OGKPerfMonitor.new(3)
	for value: float in [100.0, 1.0, 2.0, 3.0]:
		perf.add_sample(value)
	assert_eq(perf.sample_count(), 3)
	assert_near(perf.summary()["max_ms"], 3.0)


func test_engine_snapshot_has_expected_keys() -> void:
	var snap := OGKPerfMonitor.engine_snapshot()
	for key: String in ["fps", "process_ms", "objects", "nodes", "draw_calls", "static_memory_mb"]:
		assert_has(snap, key)
