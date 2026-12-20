# OGKUIKit

*extends RefCounted* · source: [`addons/opengamekit/ui/ui_kit.gd`](../../addons/opengamekit/ui/ui_kit.gd)

Helpers for building accessible menus and animating them consistently.

Animations respect a ``reduced_motion flag: they finish instantly
instead of tweening.

## Methods

### `static func button(text: String, on_pressed: Callable, min_height: int = OGKThemeFactory.MIN_TOUCH_TARGET) -> Button`

Creates a full-width button that meets the minimum touch target.

### `static func label(text: String, font_size: int = 0, color: Color = Color.WHITE) -> Label`

Creates a centred label with an optional font size and colour.

### `static func centered_column(children: Array[Control], width: float = 560.0) -> CenterContainer`

A vertical box of `children` centred in the parent, max `width` wide.

### `static func fade_in(control: CanvasItem, duration: float = 0.25, reduced_motion: bool = false) -> void`

Fades `control` in from transparent and slightly below.

### `static func pop(control: Control, strength: float = 0.25, duration: float = 0.18, reduced_motion: bool = false) -> void`

Scale "pop" for score/combo feedback. Pivot is set to the control's centre.

### `static func focus_first(root: Node) -> void`

Moves keyboard/gamepad focus to the first focusable descendant.
