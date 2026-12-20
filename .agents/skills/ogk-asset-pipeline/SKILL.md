---
name: ogk-asset-pipeline
description: Add or review art, audio, fonts and other assets in OpenGameKit - procedural _draw() visuals and OGKSfxSynth sounds by default, license records in assets/LICENSES.md, Godot import settings with ETC2/ASTC compression, and .gdignore for non-asset folders. Use when someone wants to add files to assets/ or examples/, change import settings, or replace procedural visuals/sounds.
---

# OGK asset pipeline

## When to use
- Adding any image, sound, font, model or data file the game will load.
- Replacing a procedural visual or sound with a file, or changing `.import` settings.
- A new folder must be kept out of Godot's import (tools, docs, build output).

## Current state (verified)
- FOLDBACK ships **no third-party assets**. Visuals are `_draw()` code (`FoldbackPanelView`, `FoldbackPlayerView`, `FoldbackTrackView`, `FoldbackPathPreview`). Particles are `CPUParticles2D` built in code (`FoldbackFxLayer`). Sounds are generated at startup by `OGKSfxSynth.generate()` from `FoldbackSetup.SOUNDS`. The UI theme is `StyleBoxFlat` from `OGKThemeFactory`.
- Image files: `icon.svg` (project icon; imported uncompressed, `compress/mode=0`) and `docs/images/foldback-*.png` screenshots. `docs/` has a `.gdignore`, so Godot doesn't import or export the screenshots.
- `assets/` holds only `README.md` and `LICENSES.md`. `LICENSES.md` is a table with the columns `Asset | Source | License | Notes` and accepts CC0, CC-BY (with attribution) and MIT or equivalent permissive licenses. The repo license is MIT (root `LICENSE`).
- `project.godot`: `textures/vram_compression/import_etc2_astc=true`. Renderer `gl_compatibility`.
- `.gdignore` files exist in `.agents/`, `.github/`, `build/`, `docs/`, `scripts/`, `templates/` and `tools/`. `ogk build` creates `build/.gdignore` automatically for exports inside the project.

## Workflow
1. **Prefer procedural.** Can it be drawn with `draw_*` calls or synthesised with `OGKSfxSynth` (`wave`: sine/square/triangle/saw/noise, `freq`, `freq_end`, `duration`, `attack`, `volume`, `seed`, `mix_rate`)? If so, do that. It costs no files and raises no licensing questions.
2. **License check before adding a file.** Only add assets you created or that carry a license that `assets/LICENSES.md` accepts (CC0, CC-BY with attribution, MIT or equivalent). Do not add assets when the license is unclear, "free for personal use", or AI output with unclear terms. Ask the human.
3. **Record it** as a row in the `assets/LICENSES.md` table, one row per file or pack. Asset: the path (globs allowed, e.g. `docs/images/foldback-*.png`). Source: author and URL. License: name and link. Notes: required attribution text and any modifications.
4. **Place it.** Shared or framework-neutral assets go in `assets/`. Game-only assets go under `examples/<game>/` (e.g. `examples/foldback/art/`). Framework code must not load files from game folders (ARCH001).
5. **Import settings.** Open the project once (or run `ogk test`, which re-imports when `.png`, `.svg`, `.wav` or `.ogg` files change) and commit the generated `.import` file next to the asset:
   - Textures used at runtime: keep VRAM compression (ETC2/ASTC is enabled project-wide); disable mipmaps for 2D UI and sprites unless they are scaled down a lot.
   - Pixel art: set nearest filtering on the `CanvasItem` (`texture_filter`) instead of changing the importer.
   - Audio: short SFX as WAV, music as OGG Vorbis with loop enabled in the import dock.
6. **Exclude non-assets.** A folder Godot must not import (scripts, raw source files, docs) gets an empty `.gdignore`.
7. **Register sounds** by name: `OGK.audio.register(&"name", stream)`, then `OGK.audio.play(&"name")`, the same API the synth path uses.

## Implementation standards
- Never commit an asset without its `assets/LICENSES.md` entry in the same change.
- Keep textures small and power-of-two-friendly for mobile memory. Atlas small sprites to reduce draw calls.
- `res://` paths in scripts and scenes must exist (ARCH002). Use `preload` for assets every run needs.
- Exports exclude `tests/*` and `benchmarks/*` (`exclude_filter` in every preset). Keep raw/source files out of `res://` or in a `.gdignore` folder so they are not exported.
- Do not claim conversion or optimisation tools that the repo doesn't have. There is no asset-processing command in `ogk`.

## Validation
```bash
python3 scripts/ogk.py validate          # ARCH002 for missing res:// files
python3 scripts/ogk.py test              # triggers import if assets changed
python3 scripts/ogk.py build Web         # check the reported export size before/after
```

## Examples
Sound defined as data, generated at runtime (`examples/foldback/scripts/foldback_setup.gd`):
```gdscript
const SOUNDS := {
	&"gem": {"wave": "square", "freq": 988.0, "freq_end": 1480.0, "duration": 0.09, "volume": 0.3},
	...
}
for sound_name: StringName in SOUNDS:
	OGK.audio.register(sound_name, OGKSfxSynth.generate(SOUNDS[sound_name]))
```
Spike visual as primitives that mirror correctly under `scale.x = -1` (`scripts/view/panel_view.gd` `_draw_spikes`): three `draw_colored_polygon` triangles over a translucent `draw_rect`.

## Completion criteria
- [ ] Procedural option considered first; any file added is licensed for redistribution.
- [ ] `assets/LICENSES.md` has a complete entry for every new asset.
- [ ] `.import` file committed; textures VRAM-compressed unless there's a stated reason.
- [ ] Non-asset folders carry `.gdignore`.
- [ ] `ogk validate` 0 errors, `ogk test` passes, export size change noted if measured.
