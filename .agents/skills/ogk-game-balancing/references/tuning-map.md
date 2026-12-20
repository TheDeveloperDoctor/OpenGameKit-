# FoldbackTuning map

Fields from `examples/foldback/scripts/sim/foldback_tuning.gd`, values from `examples/foldback/data/default_tuning.tres`.
"Pinned by" lists tests whose assertions depend on the value. Re-run them after a change.

## Difficulty curve (`difficulty`, an `OGKDifficultyCurve` sub-resource)
| Field | Value | Effect | Pinned by |
|---|---|---|---|
| `ramp_seconds` | 80.0 | seconds until level 1.0 | `test_runs_reach_max_difficulty_within_ninety_seconds` (needs level 1.0 by 90 s) |
| `exponent` | 0.9 | <1 front-loads difficulty, >1 back-loads it | playthrough tests indirectly |
| `start_level` | 0.0 | level at t = 0 | `test_difficulty_curve.gd` tests the class, not this value |

## Pace
| Field | Value | Effect | Pinned by |
|---|---|---|---|
| `speed_easy` / `speed_hard` | 3.0 / 8.0 rows/s | `FoldbackSim.speed()` | `test_runs_reach_max_difficulty...` (speed equals `speed_hard` at 90 s); reaction time for humans |
| `lead_in_rows` | 3 | empty rows before the first panel | `test_reset_generates_panels_ahead` (first panel `start_row`) |

## Generation (used by `FoldbackPanelGenerator`)
| Field | Value | Effect | Pinned by |
|---|---|---|---|
| `rows_easy` / `rows_hard` | 6 / 4 | panel length (clamped 2..12) | `test_difficulty_shrinks_panels_and_adds_hazards` |
| `hazard_easy` / `hazard_hard` | 0.20 / 0.42 | per-cell spike chance | same test (density must rise); `test_idle_player_dies_quickly` (avg 2-30 s); `test_attentive_player_can_survive_full_run` |
| `shift_easy` / `shift_hard` | 0.05 / 0.18 | per-cell arrow chance | playthrough tests |
| `gem_chance` | 0.14 | per-cell gem chance | scoring feel; perfect-panel frequency |
| `shield_chance` | 0.012 | per-cell shield chance (only at or above `shield_min_level`) | none directly |
| `shield_min_level` | 0.3 | level at which shields may spawn | none directly |
| `decision_min_level` | 0.1 | level above which panels must force a decision | `test_panels_above_threshold_contain_a_decision` asserts it is < 0.6 |
| `generator_attempts` | 64 | rejection-sampling budget before fallback | same test (at least 95% decisions at level 0.6); `micro.panel_generation` benchmark |

## Scoring (all multiplied by the combo multiplier)
| Field | Value | Effect | Pinned by |
|---|---|---|---|
| `clutch_rows` | 1.25 | fold within this many rows of entry counts as clutch | `test_late_necessary_fold_counts_as_clutch` (fold about 1 row ahead must count), `test_early_fold_is_not_clutch` (4 rows ahead must not), `test_late_deciding_player_earns_clutches` |
| `points_row` | 1 | per row travelled | `test_gem_collection_scores_with_multiplier` (reads value from tuning) |
| `points_gem` | 10 | per gem | same |
| `points_clutch` | 25 | per clutch fold | none directly |
| `points_perfect` | 15 | per panel with all reachable gems | none directly |
| `combo_step` | 5 | hits per multiplier step | `OGKComboTracker` tests use their own values |
| `combo_max_multiplier` | 8 | multiplier cap | |
| `combo_timeout` | 6.0 s | idle time before the combo breaks | |

## Human-readable copies to keep in sync
- `examples/foldback/design/game.json`: `difficulty.curve` ("80 s ramp, exponent 0.9"), `difficulty.scales` ("speed 3 → 8 rows/s", "panel rows 6 → 4", "spike chance 0.20 → 0.42", "arrow chance 0.05 → 0.18"), `scoring`.
- Mechanic specs in `examples/foldback/design/mechanics/` name the parameters via `source`, not their values, so they rarely need edits.

## Harness knobs
- `FoldbackAutopilot.reaction_rows` (default 3.0): how close the active panel must be before the autopilot may fold. The clutch test uses 1.0.
- `test_foldback_playthrough.gd`: `SEEDS := [1, 2, 3, 4, 5, 6, 7, 8]`, `DT := 1.0 / 60.0`, 90 s runs.
