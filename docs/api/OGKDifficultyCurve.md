# OGKDifficultyCurve

*extends Resource* · source: [`addons/opengamekit/gameplay/difficulty_curve.gd`](../../addons/opengamekit/gameplay/difficulty_curve.gd)

Deterministic difficulty level in [0, 1] as a function of elapsed time.

Keep tuning in a resource so designers (and AI balancing passes) edit numbers,
not code. ``exponent < 1 front-loads difficulty, ``> 1
back-loads it.
```gdscript
var curve := OGKDifficultyCurve.new()
curve.ramp_seconds = 75.0
var speed := curve.lerp_at(elapsed, 3.0, 9.0)
```

## Exported properties

- `ramp_seconds: float`
- `exponent: float`
- `start_level: float`

## Methods

### `func level_at(seconds: float) -> float`

Difficulty level in [0, 1] after `seconds`.

### `func lerp_at(seconds: float, easy: float, hard: float) -> float`

Interpolates between `easy` and `hard` using `level_at`.
