# ADR 0003: FOLDBACK uses four lanes

- **Status:** accepted
- **Date:** 2026-12-20

## Context

FOLDBACK's single action is the **fold**: a tap mirrors the next panel left to right across the
track centre. A player whose path runs into a spike folds the panel, so the spike moves to the other
side.

Mirroring maps lane `i` to lane `LANES - 1 - i` (`FoldbackPanel.mirror_lane`). With an odd number
of lanes, the centre lane maps onto itself. With **3 lanes**, lane 1 stays lane 1. A player standing
in the centre lane sees exactly the same cell in front of them whether the panel is folded or not,
so folding can **never** change their outcome there. Testing ran into this problem: a fold does
nothing for a centre-lane player.

That breaks the core promise of the game: "every panel is survivable from every lane by choosing the
right orientation" (`FoldbackPanelGenerator.is_fair`). From the centre lane of a 3-lane track,
there is no choice to make. A spike straight ahead in the centre lane would be unavoidable, so the
generator would have to ban centre spikes entirely, and the centre lane would become a permanent
safe spot.

## Decision

FOLDBACK uses **four lanes** (`FoldbackPanel.LANES := 4`). Mirroring maps `0 ↔ 3` and `1 ↔ 2`, and no
lane is its own mirror image. The code records the reason next to the constant:

```gdscript
## A foldable section of the track: [member rows] × [constant LANES] cells.
## LANES is even on purpose: with an odd count the centre lane mirrors onto
## itself, so folding could never matter for a player standing in it.
```

The mechanic spec makes it a rule (`examples/foldback/design/mechanics/fold.json`): "The lane count
is even so no lane is its own mirror image". A test guards it in
`tests/godot/foldback/test_foldback_panel.gd`:

```gdscript
func test_every_lane_changes_under_mirror() -> void:
	for lane in P.LANES:
		assert_ne(P.mirror_lane(lane), lane, "lane %d must not be its own mirror" % lane)
```

## Consequences

- Every lane has a real decision. Above difficulty level `decision_min_level` (0.1), the generator
  requires at least one entry lane where exactly one orientation survives (`has_decision`). Tests
  check fairness and decisions across many seeds.
- The player starts in lane 1 (`FoldbackSim.START_LANE`), one of the two inner lanes. There is no
  middle lane.
- The track is 600 px wide (4 × `LANE_WIDTH` 150) in the 720 px viewport. That leaves space for the
  rails while keeping each lane comfortably above the 88 px touch-target guideline. Touch input is
  not lane-based anyway: any tap folds.
- Generation cost scales with lanes. `FoldbackPanelGenerator` documents
  O(attempts × rows × LANES²) per panel, and the recorded benchmark shows about 215 µs per panel on
  the test laptop ([benchmarks.md](../benchmarks.md)).
- Changing `LANES` later would break the even-count rule, the tests and the layout. Treat it as
  fixed.

## Alternatives considered

- **3 lanes, with centre spikes banned:** removes the problem, but the centre lane becomes
  always safe, and the fold matters less.
- **3 lanes, folding around a lane edge instead of the centre:** the mirror would no longer be
  symmetric, the rule gets harder to read at a glance, and visuals and rules could disagree.
- **2 lanes:** valid (no fixed point), but too few patterns to stay interesting for a 90-second
  session.
- **6 lanes:** valid, but lanes become narrow on a portrait phone and panels become harder to read in
  the time available at top speed (8 rows per second).
