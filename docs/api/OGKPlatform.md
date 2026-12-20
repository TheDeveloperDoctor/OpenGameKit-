# OGKPlatform

*extends RefCounted* · source: [`addons/opengamekit/platform/platform.gd`](../../addons/opengamekit/platform/platform.gd)

Small platform abstraction so game code never branches on OS names directly.

## Methods

### `static func is_mobile() -> bool`

### `static func is_web() -> bool`

### `static func is_touch_primary() -> bool`

True on phones/tablets and on web builds running in a mobile browser.

### `static func is_headless() -> bool`

### `static func vibrate(duration_ms: int) -> void`

Short vibration on devices that support it; silently ignored elsewhere.

### `static func safe_area_insets(viewport: Viewport) -> Vector4`

Safe-area insets in viewport coordinates (left, top, right, bottom).
Zero on desktop and web, where the window is the safe area.
