extends Node
# ogk-ignore: GD004 (prints test results to stdout by design)
## Headless test runner. Launched by [code]ogk test[/code]:
## [codeblock]
## godot --headless --path . res://addons/opengamekit/testing/test_runner.tscn -- \
##     --dir=res://tests/godot --report=/abs/path/report.json [--filter=combo]
## [/codeblock]
## Discovers [code]test_*.gd[/code] files extending [OGKTestCase], runs every
## [code]test_*[/code] method and writes a JSON report designed for both humans
## and AI agents (file, test, failure messages, timings). Exit code 0 = all passed.

const REPORT_PREFIX := "OGK_TEST_REPORT_PATH="
const DEFAULT_DIR := "res://tests/godot"  # ogk-ignore: ARCH001 (project convention, override with --dir)

var _dirs: PackedStringArray = []
var _report_path: String = ""
var _filter: String = ""


func _ready() -> void:
	_parse_args(OS.get_cmdline_user_args())
	var files: PackedStringArray = []
	for dir in _dirs:
		files.append_array(_find_tests(dir))
	files.sort()
	var started := Time.get_ticks_msec()
	var results: Array[Dictionary] = []
	for path in files:
		results.append_array(await _run_file(path))
	var report := _build_report(results, Time.get_ticks_msec() - started)
	_print_summary(report)
	_write_report(report)
	get_tree().quit(0 if int(report["failed"]) == 0 and int(report["errors"]) == 0 else 1)


func _parse_args(args: PackedStringArray) -> void:
	for arg in args:
		if arg.begins_with("--dir="):
			_dirs.append(arg.trim_prefix("--dir="))
		elif arg.begins_with("--report="):
			_report_path = arg.trim_prefix("--report=")
		elif arg.begins_with("--filter="):
			_filter = arg.trim_prefix("--filter=")
	if _dirs.is_empty():
		_dirs.append(DEFAULT_DIR)


func _find_tests(dir_path: String) -> PackedStringArray:
	var found: PackedStringArray = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		push_error("Test directory not found: %s" % dir_path)
		return found
	for file in dir.get_files():
		if file.begins_with("test_") and file.ends_with(".gd"):
			found.append(dir_path.path_join(file))
	for sub in dir.get_directories():
		found.append_array(_find_tests(dir_path.path_join(sub)))
	return found


func _run_file(path: String) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var script := load(path) as GDScript
	if script == null or not script.can_instantiate():
		results.append(_result(path, "<load>", "error", ["Script failed to load or parse"], 0))
		return results
	var case := script.new() as OGKTestCase
	if case == null:
		results.append(_result(path, "<load>", "error", ["Script does not extend OGKTestCase"], 0))
		return results
	add_child(case)
	for method in _test_methods(case):
		if not _filter.is_empty() and not (path + method).contains(_filter):
			continue
		results.append(await _run_test(case, path, method))
	case.queue_free()
	await get_tree().process_frame
	return results


func _run_test(case: OGKTestCase, path: String, method: String) -> Dictionary:
	case._reset_result()
	var started := Time.get_ticks_usec()
	if case.has_method("before_each"):
		await case.call("before_each")
	await case.call(method)
	if case.has_method("after_each"):
		await case.call("after_each")
	var elapsed_ms := (Time.get_ticks_usec() - started) / 1000.0
	var status := "passed"
	if not case._failures.is_empty():
		status = "failed"
	elif not case._pending_reason.is_empty():
		status = "pending"
	elif case._assertions == 0:
		status = "failed"
		case._failures.append("test made no assertions")
	var messages: Array[String] = case._failures.duplicate()
	if status == "pending":
		messages.append(case._pending_reason)
	return _result(path, method, status, messages, elapsed_ms)


func _test_methods(case: OGKTestCase) -> PackedStringArray:
	var names: PackedStringArray = []
	for info: Dictionary in case.get_script().get_script_method_list():
		var method_name := String(info["name"])
		if method_name.begins_with("test_") and not names.has(method_name):
			names.append(method_name)
	return names


func _result(file: String, test: String, status: String, messages: Array[String], ms: float) -> Dictionary:
	return {"file": file, "test": test, "status": status, "messages": messages, "duration_ms": snappedf(ms, 0.01)}


func _build_report(results: Array[Dictionary], total_ms: int) -> Dictionary:
	var counts := {"passed": 0, "failed": 0, "pending": 0, "error": 0}
	for r in results:
		counts[r["status"]] += 1
	return {
		"tool": "ogk-test-runner",
		"godot_version": Engine.get_version_info()["string"],
		"total": results.size(),
		"passed": counts["passed"],
		"failed": counts["failed"],
		"pending": counts["pending"],
		"errors": counts["error"],
		"duration_ms": total_ms,
		"results": results,
	}


func _print_summary(report: Dictionary) -> void:
	for r: Dictionary in report["results"]:
		if r["status"] == "passed":
			continue
		print("[%s] %s::%s" % [String(r["status"]).to_upper(), r["file"], r["test"]])
		for message: String in r["messages"]:
			print("    - " + message)
	print(
		(
			"OGK tests: %d passed, %d failed, %d pending, %d errors (%d ms)"
			% [report["passed"], report["failed"], report["pending"], report["errors"], report["duration_ms"]]
		)
	)


func _write_report(report: Dictionary) -> void:
	if _report_path.is_empty():
		return
	var file := FileAccess.open(_report_path, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write test report to %s" % _report_path)
		return
	file.store_string(JSON.stringify(report, "  "))
	print(REPORT_PREFIX + _report_path)
