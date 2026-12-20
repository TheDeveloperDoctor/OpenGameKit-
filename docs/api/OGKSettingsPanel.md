# OGKSettingsPanel

*extends PanelContainer* · source: [`addons/opengamekit/ui/settings_panel.gd`](../../addons/opengamekit/ui/settings_panel.gd)

Settings screen generated from `OGKSettings` definitions.

Floats with min/max become sliders, bools become toggles, settings with
``choices become option buttons. Labels are translation keys.
Changes apply immediately; `closed` fires from the Back button so the
owner can flush the save file.

## Signals

- `closed`

## Methods

### `func setup(settings: OGKSettings, title: String = "SETTINGS_TITLE") -> void`

Builds the panel for `settings`. Call before adding it to the tree.
