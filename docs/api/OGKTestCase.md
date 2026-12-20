# OGKTestCase

*extends Node* · source: [`addons/opengamekit/testing/test_case.gd`](../../addons/opengamekit/testing/test_case.gd)

Base class for headless GDScript tests run by ``ogk test.

Every method named ``test_* is a test. Optional hooks:
``before_each() / ``after_each(). Tests may
``await (e.g. ``await wait_frames(2)); the case is a
`Node` inside the running tree so scenes can be instanced into it.
```gdscript
extends OGKTestCase
func test_combo_multiplier() -> void:
var combo := OGKComboTracker.new(5)
combo.hit(5)
assert_eq(combo.multiplier(), 2)
```

## Methods

### `func assert_true(condition: bool, message: String = "") -> void`

### `func assert_false(condition: bool, message: String = "") -> void`

### `func assert_eq(actual: Variant, expected: Variant, message: String = "") -> void`

### `func assert_ne(actual: Variant, unexpected: Variant, message: String = "") -> void`

### `func assert_near(actual: float, expected: float, tolerance: float = 0.0001, message: String = "") -> void`

### `func assert_between(actual: float, low: float, high: float, message: String = "") -> void`

### `func assert_null(value: Variant, message: String = "") -> void`

### `func assert_not_null(value: Variant, message: String = "") -> void`

### `func assert_has(container: Variant, item: Variant, message: String = "") -> void`

### `func fail(message: String) -> void`

Records a failure unconditionally.

### `func pending(reason: String) -> void`

Marks the current test as pending (reported, not failed). Use for
scaffolded behaviour that is specified but not implemented yet.

### `func wait_frames(count: int = 1) -> void`

Waits `count` process frames.

### `func watch(sig: Signal) -> Array`

Collects emissions of `sig` into an Array of argument arrays.
```gdscript
var calls := watch(health.died)
health.damage(1)
assert_eq(calls.size(), 1)
```
