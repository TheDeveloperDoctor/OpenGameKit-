class_name OGKPlatform
extends RefCounted
## Small platform abstraction so game code never branches on OS names directly.


static func is_mobile() -> bool:
	return OS.has_feature("mobile")


static func is_web() -> bool:
	return OS.has_feature("web")


## True on phones/tablets and on web builds running in a mobile browser.
static func is_touch_primary() -> bool:
	return is_mobile() or (is_web() and DisplayServer.is_touchscreen_available())


static func is_headless() -> bool:
	return DisplayServer.get_name() == "headless"


## Short vibration on devices that support it; silently ignored elsewhere.
static func vibrate(duration_ms: int) -> void:
	if duration_ms > 0 and (is_mobile() or is_web()):
		Input.vibrate_handheld(duration_ms)


## Safe-area insets in viewport coordinates (left, top, right, bottom).
## Zero on desktop and web, where the window is the safe area.
static func safe_area_insets(viewport: Viewport) -> Vector4:
	if not is_mobile():
		return Vector4.ZERO
	var window_size := Vector2(DisplayServer.window_get_size())
	if window_size.x <= 0.0 or window_size.y <= 0.0:
		return Vector4.ZERO
	var safe := Rect2(DisplayServer.get_display_safe_area())
	var scale := viewport.get_visible_rect().size / window_size
	return Vector4(
		safe.position.x * scale.x,
		safe.position.y * scale.y,
		(window_size.x - safe.end.x) * scale.x,
		(window_size.y - safe.end.y) * scale.y
	)
