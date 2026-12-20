class_name OGKTestCase
extends Node
## Base class for headless GDScript tests run by [code]ogk test[/code].
##
## Every method named [code]test_*[/code] is a test. Optional hooks:
## [code]before_each()[/code] / [code]after_each()[/code]. Tests may
## [code]await[/code] (e.g. [code]await wait_frames(2)[/code]); the case is a
## [Node] inside the running tree so scenes can be instanced into it.
## [codeblock]
## extends OGKTestCase
## func test_combo_multiplier() -> void:
##     var combo := OGKComboTracker.new(5)
##     combo.hit(5)
##     assert_eq(combo.multiplier(), 2)
## [/codeblock]

var _failures: Array[String] = []
var _pending_reason: String = ""
var _assertions: int = 0


func assert_true(condition: bool, message: String = "") -> void:
	_check(condition, "expected true" if message.is_empty() else message)


func assert_false(condition: bool, message: String = "") -> void:
	_check(not condition, "expected false" if message.is_empty() else message)


func assert_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	var same: bool = typeof(actual) == typeof(expected) and actual == expected
	if not same and _both_numbers(actual, expected):
		same = float(actual) == float(expected)
	_check(same, _describe("expected %s, got %s" % [_fmt(expected), _fmt(actual)], message))


func assert_ne(actual: Variant, unexpected: Variant, message: String = "") -> void:
	_check(actual != unexpected, _describe("did not expect %s" % _fmt(unexpected), message))


func assert_near(actual: float, expected: float, tolerance: float = 0.0001, message: String = "") -> void:
	_check(
		absf(actual - expected) <= tolerance,
		_describe("expected %s ± %s, got %s" % [expected, tolerance, actual], message)
	)


func assert_between(actual: float, low: float, high: float, message: String = "") -> void:
	_check(actual >= low and actual <= high, _describe("expected %s in [%s, %s]" % [actual, low, high], message))


func assert_null(value: Variant, message: String = "") -> void:
	_check(value == null, _describe("expected null, got %s" % _fmt(value), message))


func assert_not_null(value: Variant, message: String = "") -> void:
	_check(value != null, _describe("expected a value, got null", message))


func assert_has(container: Variant, item: Variant, message: String = "") -> void:
	var found := false
	if container is Array or container is Dictionary or container is String:
		found = container.has(item)
	elif container is PackedStringArray:
		found = (container as PackedStringArray).has(String(item))
	_check(found, _describe("%s not found in %s" % [_fmt(item), _fmt(container)], message))


## Records a failure unconditionally.
func fail(message: String) -> void:
	_check(false, message)


## Marks the current test as pending (reported, not failed). Use for
## scaffolded behaviour that is specified but not implemented yet.
func pending(reason: String) -> void:
	_pending_reason = reason


## Waits [param count] process frames.
func wait_frames(count: int = 1) -> void:
	for i in count:
		await get_tree().process_frame


## Collects emissions of [param sig] into an Array of argument arrays.
## [codeblock]
## var calls := watch(health.died)
## health.damage(1)
## assert_eq(calls.size(), 1)
## [/codeblock]
func watch(sig: Signal) -> Array:
	var calls: Array = []
	var recorder := func(a: Variant = null, b: Variant = null, c: Variant = null, d: Variant = null) -> void:
		var args: Array = [a, b, c, d]
		while not args.is_empty() and args.back() == null:
			args.pop_back()
		calls.append(args)
	sig.connect(recorder)
	return calls


func _check(condition: bool, message: String) -> void:
	_assertions += 1
	if condition:
		return
	var frame := _caller_frame()
	_failures.append("%s (line %s)" % [message, frame.get("line", "?")])


func _caller_frame() -> Dictionary:
	for frame: Dictionary in get_stack():
		if not String(frame.get("source", "")).ends_with("test_case.gd"):
			return frame
	return {}


func _reset_result() -> void:
	_failures.clear()
	_pending_reason = ""
	_assertions = 0


static func _describe(detail: String, message: String) -> String:
	return detail if message.is_empty() else "%s: %s" % [message, detail]


static func _both_numbers(a: Variant, b: Variant) -> bool:
	return (a is int or a is float) and (b is int or b is float)


static func _fmt(value: Variant) -> String:
	return '"%s"' % value if value is String or value is StringName else str(value)
