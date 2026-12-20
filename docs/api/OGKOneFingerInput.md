# OGKOneFingerInput

*extends Node* · source: [`addons/opengamekit/input/one_finger_input.gd`](../../addons/opengamekit/input/one_finger_input.gd)

Unified one-finger gestures from touch, mouse and keyboard.

Tracks only the first finger down (extra fingers are ignored), so a game
designed with this node is playable one-handed. Emits `tapped` on
press by default — waiting for release adds ~80–150 ms of perceived lag in
arcade games. Keyboard ``ui_accept maps to a tap at the screen
centre for accessibility (switch devices, keyboards, TV remotes).
    
Uses `Node._unhandled_input`, so UI controls consume their touches first.

## Signals

- `pressed(position: Vector2)`
- `tapped(position: Vector2)`
- `swiped(direction: Vector2i, start_position: Vector2)`
- `hold_started(position: Vector2)`
- `released(position: Vector2, duration: float)`

## Exported properties

- `tap_on_press: bool`
- `swipe_min_distance: float`
- `tap_max_duration: float`
- `hold_min_duration: float`
- `enabled: bool`
- `keyboard_taps: bool`

## Methods

### `func cancel() -> void`

Cancels the current gesture (e.g. when the game pauses mid-touch).
