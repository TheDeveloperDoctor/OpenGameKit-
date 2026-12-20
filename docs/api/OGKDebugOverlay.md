# OGKDebugOverlay

*extends CanvasLayer* · source: [`addons/opengamekit/debug/debug_overlay.gd`](../../addons/opengamekit/debug/debug_overlay.gd)

On-screen performance readout (FPS, frame time, draw calls, nodes, memory).

Refreshes a few times per second from a `Timer` rather than every frame,
so leaving it on barely affects what it measures. Toggle with F3 or the
``show_fps setting.

## Methods

### `func set_overlay_visible(value: bool) -> void`
