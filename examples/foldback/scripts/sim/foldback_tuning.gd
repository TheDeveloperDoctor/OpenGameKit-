class_name FoldbackTuning
extends Resource
## Every gameplay number in FOLDBACK. Balance by editing
## [code]data/default_tuning.tres[/code], not code.
## "easy" values apply at difficulty level 0, "hard" values at level 1.

@export var difficulty: OGKDifficultyCurve

@export_group("Pace")
## Rows travelled per second.
@export var speed_easy: float = 3.0
@export var speed_hard: float = 8.0
## Empty rows before the first panel.
@export var lead_in_rows: int = 3

@export_group("Generation")
@export var rows_easy: int = 6
@export var rows_hard: int = 4
@export_range(0.0, 1.0) var hazard_easy: float = 0.2
@export_range(0.0, 1.0) var hazard_hard: float = 0.42
@export_range(0.0, 1.0) var shift_easy: float = 0.05
@export_range(0.0, 1.0) var shift_hard: float = 0.18
@export_range(0.0, 1.0) var gem_chance: float = 0.14
@export_range(0.0, 1.0) var shield_chance: float = 0.012
@export_range(0.0, 1.0) var shield_min_level: float = 0.3
## Above this level, generated panels must force at least one real decision.
@export_range(0.0, 1.0) var decision_min_level: float = 0.1
@export var generator_attempts: int = 64

@export_group("Scoring")
## A fold within this many rows of entering a panel counts as a clutch.
@export var clutch_rows: float = 1.25
@export var points_row: int = 1
@export var points_gem: int = 10
@export var points_clutch: int = 25
@export var points_perfect: int = 15
@export var combo_step: int = 5
@export var combo_max_multiplier: int = 8
@export var combo_timeout: float = 6.0
