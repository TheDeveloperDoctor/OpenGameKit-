# OGKCameraShake2D

*extends Camera2D* · source: [`addons/opengamekit/camera/camera_shake_2d.gd`](../../addons/opengamekit/camera/camera_shake_2d.gd)

Trauma-based screen shake that only processes while shaking.

Shake strength is ``trauma², so small hits feel subtle and big
hits feel big. Disable it via `shake_enabled` for reduced-motion players.

## Exported properties

- `shake_enabled: bool`
- `max_offset: Vector2`
- `max_roll: float`
- `decay: float`

## Methods

### `func add_trauma(amount: float) -> void`

Adds `amount` (0..1) trauma and starts shaking.

### `func stop_shake() -> void`

Stops shaking immediately.
