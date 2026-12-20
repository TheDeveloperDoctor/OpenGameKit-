extends Node
# ogk-ignore: GD004 (prints its summary to stdout by design)
## Loads every GDScript under the given roots and reports parse/compile failures
## as JSON. Used by [code]ogk validate --godot[/code].
## [codeblock]
## godot --headless --path . res://addons/opengamekit/testing/script_checker.tscn -- \
##     --root=res://addons --root=res://examples --report=/abs/path/check.json
## [/codeblock]

var _roots: PackedStringArray = []
var _report_path: String = ""


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--root="):
			_roots.append(arg.trim_prefix("--root="))
		elif arg.begins_with("--report="):
			_report_path = arg.trim_prefix("--report=")
	if _roots.is_empty():
		_roots.append("res://")
	var checked: Array[String] = []
	var failed: Array[String] = []
	for root in _roots:
		for path in _collect(root):
			checked.append(path)
			if not _compiles(path):
				failed.append(path)
	var report := {"tool": "ogk-script-checker", "checked": checked.size(), "failed": failed}
	if not _report_path.is_empty():
		var file := FileAccess.open(_report_path, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(report, "  "))
	print("OGK script check: %d scripts, %d failed" % [checked.size(), failed.size()])
	get_tree().quit(0 if failed.is_empty() else 1)


func _compiles(path: String) -> bool:
	var resource := ResourceLoader.load(path, "GDScript")
	if resource == null:
		return false
	var script := resource as GDScript
	return script != null and script.can_instantiate()


func _collect(dir_path: String) -> PackedStringArray:
	var found: PackedStringArray = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return found
	if dir.file_exists(".gdignore"):
		return found
	for file in dir.get_files():
		if file.ends_with(".gd"):
			found.append(dir_path.path_join(file))
	for sub in dir.get_directories():
		if not sub.begins_with("."):
			found.append_array(_collect(dir_path.path_join(sub)))
	return found
