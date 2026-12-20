# OGKSfxSynth

*extends RefCounted* · source: [`addons/opengamekit/audio/sfx_synth.gd`](../../addons/opengamekit/audio/sfx_synth.gd)

Generates short sound effects procedurally as `AudioStreamWAV`.

Zero asset files, zero licensing questions, a few KB of RAM per effect.
Generation is deterministic (seeded noise) so builds are reproducible.
```gdscript
var blip := OGKSfxSynth.generate({"wave": "square", "freq": 880.0, "freq_end": 1320.0, "duration": 0.08})
OGK.audio.register(&"gem", blip)
```
Parameters (all optional): ``wave ("sine", "square", "triangle",
"saw", "noise"), ``freq, ``freq_end (Hz, linear sweep),
``duration (s), ``attack (s), ``volume (0..1),
``seed (noise), ``mix_rate (Hz).

## Methods

### `static func generate(params: Dictionary) -> AudioStreamWAV`

Builds a mono 16-bit `AudioStreamWAV` from `params`. O(samples).
