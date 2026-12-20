# Asset licenses

Every non-code asset in this repository must be listed here with its source and license.
Only CC0, CC-BY (with attribution below), MIT or equivalent permissive licenses are accepted.

| Asset | Source | License | Notes |
|---|---|---|---|
| `icon.svg` | Original, made for this repo | MIT (repo license) | Hand-written SVG |
| `docs/images/foldback-*.png` | Screenshots of FOLDBACK (web build) | MIT (repo license) | Captured from this project |

FOLDBACK ships **no image, audio or font files of its own**:

- Graphics are drawn at runtime with `CanvasItem` drawing calls (`examples/foldback/scripts/view/`).
- Sounds are synthesized at startup by `OGKSfxSynth` from parameters in `examples/foldback/scripts/foldback_setup.gd`.
- Text uses Godot's built-in default font (part of the engine; see Godot's license).
