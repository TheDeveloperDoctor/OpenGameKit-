# OGKSafeAreaContainer

*extends MarginContainer* · source: [`addons/opengamekit/ui/safe_area_container.gd`](../../addons/opengamekit/ui/safe_area_container.gd)

Keeps children clear of notches, rounded corners and gesture bars on phones.

Fills its parent and applies `OGKPlatform.safe_area_insets` plus a
constant `padding`. Re-applies when the viewport size changes
(rotation, foldables, split screen).

## Exported properties

- `padding: int`
