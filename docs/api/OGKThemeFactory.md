# OGKThemeFactory

*extends RefCounted* · source: [`addons/opengamekit/ui/theme_factory.gd`](../../addons/opengamekit/ui/theme_factory.gd)

Builds a complete, touch-friendly `Theme` from a small palette in code.

No texture assets: flat rounded style boxes are cheap to render and scale to
any DPI. Buttons get a minimum height of `MIN_TOUCH_TARGET` px
(viewport units) and a visible focus ring for keyboard/switch navigation.

## Methods

### `static func build(palette: Dictionary = {}, font_size: int = 32, corner_radius: int = 18) -> Theme`

`palette` overrides keys of `DEFAULT_PALETTE`.

### `static func palette_of(theme: Theme) -> Dictionary`

Palette stored on a theme built by `build`.
