---
name: ogk-procedural-generation
description: Build or change seeded procedural content generators in OpenGameKit using FOLDBACK's pattern - injected RandomNumberGenerator, rejection sampling with a fairness predicate shared with the live rules, bounded attempts, a guaranteed safe fallback, and statistical plus determinism tests. Use when touching FoldbackPanelGenerator or writing a new level/content generator.
---

# OGK procedural generation

## When to use
- Changing how FOLDBACK panels are generated (`examples/foldback/scripts/sim/foldback_panel_generator.gd`).
- Adding any generator (levels, waves, patterns) to a game built on the framework.
- A bug report says "impossible panel", "same panel every run" or "replay differs".

## Workflow
1. Read `foldback_panel_generator.gd`, `foldback_panel.gd` and `design/mechanics/procedural_panels.json`. The spec's rules are the generator's contract.
2. Write the change as spec rules first (see `$ogk-mechanic-design`), e.g. "No row is entirely spikes".
3. Implement inside the generator with these invariants:
   - The RNG is passed in. `FoldbackSim` owns `_rng`, seeds it in `reset(run_seed)`, and hands it to `FoldbackPanelGenerator.new(_rng, tuning)`.
   - The validity predicate uses the same movement rules as gameplay (`FoldbackPanel.simulate`/`step_lane`). Never re-implement rules in the generator.
   - Rejection sampling is bounded by `FoldbackTuning.generator_attempts` and ends in a deterministic safe fallback (`_fallback_cells`).
   - Difficulty enters only through `level` (0..1) lerping easy/hard tuning values.
4. Add tests: determinism, the invariant over many samples at several levels, and the fallback rate.
5. Check the whole-run effect with the playthrough tests (fairness and challenge).

## Implementation standards
- Never call global `randf()`/`randi()` in generators. Every random draw goes through the injected RNG, so seed plus call order fully determines output.
- Any extra RNG draw changes every later panel for that seed. That is expected, but saved seeds from older builds will no longer replay identically. Mention it in `CHANGELOG.md`.
- Keep generation O(attempts × rows × LANES²) or better and state the cost in the class doc. `ogk benchmark` reports `micro.panel_generation.us_each`.
- Generated data is plain (`PackedByteArray` cells, `FoldbackPanel` `RefCounted`), with no nodes, so tests and the autopilot can use it headlessly.
- If you raise hazards or lower attempts, measure the fallback rate. `test_panels_above_threshold_contain_a_decision` requires at least 95% of level-0.6 panels to contain a decision.
- Fairness may never rely on random pickups (shields).

## Validation
```bash
python3 scripts/ogk.py test --filter test_foldback_generator
python3 scripts/ogk.py test --filter test_foldback_playthrough
python3 scripts/ogk.py test --filter test_same_seed_and_inputs_replay_identically
python3 scripts/ogk.py benchmark          # compare micro.panel_generation.us_each with benchmarks/results/*.json
python3 scripts/ogk.py validate
```

## Examples
Bounded rejection sampling with a fallback (`foldback_panel_generator.gd`):
```gdscript
func generate(start_row: int, level: float) -> FoldbackPanel:
	var rows := clampi(roundi(lerpf(_tuning.rows_easy, _tuning.rows_hard, level)), 2, 12)
	var needs_decision := level >= _tuning.decision_min_level
	for attempt in _tuning.generator_attempts:
		var cells := _random_cells(rows, level)
		if is_fair(cells, rows) and (not needs_decision or has_decision(cells, rows)):
			return FoldbackPanel.new(start_row, rows, cells)
	return FoldbackPanel.new(start_row, rows, _fallback_cells(rows))
```
Fairness predicate built on the live movement rules:
```gdscript
static func is_fair(cells: PackedByteArray, rows: int) -> bool:
	for lane in P.LANES:
		if not (P.simulate(cells, rows, lane, false)["alive"] or P.simulate(cells, rows, lane, true)["alive"]):
			return false
	return true
```
Statistical test across levels (`tests/godot/foldback/test_foldback_generator.gd`, `SAMPLES_PER_LEVEL := 300`):
```gdscript
for level: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
	for i in SAMPLES_PER_LEVEL:
		var panel := gen.generate(0, level)
		if not FoldbackPanelGenerator.is_fair(panel.cells, panel.rows):
			unfair += 1
assert_eq(unfair, 0, "unfair panels generated")
```
Determinism test: two generators with `rng.seed = 7` must produce equal `cells` for 20 panels (`test_generation_is_deterministic_per_seed`).

## Completion criteria
- [ ] All randomness flows from the injected, seeded RNG; same seed gives identical output (tested).
- [ ] Validity uses the gameplay rules' own functions; invariant tests cover several difficulty levels.
- [ ] Attempts are bounded and the fallback is safe; the decision rate is still at least 95% at level 0.6.
- [ ] Playthrough tests pass: autopilot survives 90 s on seeds 1-8 and idle play still dies.
- [ ] Spec rules, `CHANGELOG.md` (including the seed-compatibility note) and the generation cost are updated.
