class_name OGKDifficultyCurve
extends Resource
## Deterministic difficulty level in [0, 1] as a function of elapsed time.
##
## Keep tuning in a resource so designers (and AI balancing passes) edit numbers,
## not code. [code]exponent < 1[/code] front-loads difficulty, [code]> 1[/code]
## back-loads it.
## [codeblock]
## var curve := OGKDifficultyCurve.new()
## curve.ramp_seconds = 75.0
## var speed := curve.lerp_at(elapsed, 3.0, 9.0)
## [/codeblock]

## Seconds until the curve reaches level 1.0.
@export_range(0.0, 600.0, 0.5) var ramp_seconds: float = 60.0
## Shape of the ramp. 1.0 is linear.
@export_range(0.1, 4.0, 0.05) var exponent: float = 1.0
## Level at t = 0.
@export_range(0.0, 1.0, 0.01) var start_level: float = 0.0


## Difficulty level in [0, 1] after [param seconds].
func level_at(seconds: float) -> float:
	if ramp_seconds <= 0.0:
		return 1.0
	var t := clampf(seconds / ramp_seconds, 0.0, 1.0)
	return clampf(start_level + (1.0 - start_level) * pow(t, exponent), 0.0, 1.0)


## Interpolates between [param easy] and [param hard] using [method level_at].
func lerp_at(seconds: float, easy: float, hard: float) -> float:
	return lerpf(easy, hard, level_at(seconds))
