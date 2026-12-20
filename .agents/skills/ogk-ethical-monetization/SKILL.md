---
name: ogk-ethical-monetization
description: Evaluate or design monetization for OpenGameKit games under the repo's ethics rules - no pay-to-win, no energy systems, no forced waiting, no mandatory ads, optional rewarded ads and cosmetic IAP only, transparent pricing, protection of minors - and keep the game spec's monetization block valid. Use when anyone proposes ads, in-app purchases, currencies, timers or store features; FOLDBACK itself has none.
---

# OGK ethical monetization

## When to use
- Proposals for ads, IAP, premium currency, battle passes, "continue" purchases, timers or daily-login rewards.
- Editing the `monetization` block of `examples/<game>/design/game.json`.
- Reviewing a design or PR for dark patterns.

## Facts about this repo
- **FOLDBACK has no ads and no in-app purchases.** `examples/foldback/design/game.json`:
  `"monetization": {"ads": "none", "iap": "none", "energy_system": false, "pay_to_win": false}`.
- **No ad SDK, store/billing plugin or IAP code exists** in the framework or the game. Adding one is a new third-party dependency: it needs explicit human approval and a license and privacy review. Do not write code that pretends one exists.
- Schema (`addons/opengamekit/schemas/game_spec.schema.json`): `monetization` requires `ads` (`none` | `optional_rewarded` | `interstitial`), `iap` (`none` | `cosmetic` | `remove_ads` | `content`), `energy_system` (bool) and `pay_to_win`, which only accepts `false`. Setting it to `true` is a SPEC001 error.
- Repo policy (AGENTS.md §5) is **stricter than the schema**. The schema can express `interstitial` and `energy_system: true`, but this repo forbids energy systems, forced waiting and mandatory ads.

## Principles (apply all)
1. **No pay-to-win.** Money never buys score, survival, difficulty reduction, shields, extra lives or leaderboard advantage.
2. **No energy or stamina systems**, and no limits on how many runs a player may start.
3. **No forced waiting.** Restart stays instant (`session.restart: "instant"`, `game.gd` `restart()`). No timers that can be skipped for money.
4. **No mandatory ads.** No interstitials between runs, on launch or on death.
5. **Rewarded ads only if optional:** the player opts in, the reward is small and non-competitive (e.g. a cosmetic unlock), the game is fully playable without it, and there's a frequency cap. Rewarded ads must never sit on the Retry path.
6. **Cosmetic IAP only** (trails, palettes, panel skins). Gameplay stays identical for paying and non-paying players.
7. **Transparent pricing.** Show the real store price in local currency from the store API. No premium currency that hides the cost and no bundles designed to leave leftovers. Paid random rewards (loot boxes) are restricted in some jurisdictions; do not add them.
8. **Respect minors.** Assume children may play: no personalised ads or tracking without a lawful basis and age-appropriate settings, purchases only behind the platform's own purchase confirmation, no pressure copy ("only 2 minutes left!").
9. **Regional purchasing power.** Use store price tiers or localised pricing instead of a single converted USD price.
10. **One-time "support the developer" or remove-ads purchases are fine** if they unlock nothing competitive.

## Workflow
1. Classify the proposal against the principles. If any is violated, recommend the closest compliant alternative (e.g. "continue for an ad" → "cosmetic unlock for an optional ad, shown on the menu").
2. Update `game.json` `monetization` to the honest values. Never set `pay_to_win: true` (schema-invalid) and never `energy_system: true` (repo policy).
3. Keep any future integration behind a game-side interface with a no-op implementation, so headless tests, the autopilot and Web/Linux builds run without an SDK. Framework code must stay SDK-free unless it's a generic, game-agnostic service.
4. Add acceptance criteria to `game.json` `acceptance` (FOLDBACK has "No ads, no energy, no waiting, no pay-to-win").
5. Ask a human before adding any dependency, account, store listing or privacy-policy change.

## Validation
```bash
python3 scripts/ogk.py validate        # SPEC001 rejects pay_to_win: true and bad enum values
python3 scripts/ogk.py test --filter test_death_shows_results_and_retry_restarts_instantly
python3 scripts/ogk.py test
```

## Examples
Instant retry, with no gate between death and the next run (`examples/foldback/scripts/game.gd`):
```gdscript
## Starts a new run immediately (no loading, no fade).
func restart() -> void:
	sim.reset(_next_seed())
	_world.reset_visuals()
```
The only delay is a 0.35 s debounce against panic taps (`FoldbackResults.INPUT_GUARD_SECONDS`), documented as "a debounce, not a wait".

## Completion criteria
- [ ] The proposal meets all ten principles, or a compliant alternative is recommended instead.
- [ ] `game.json` `monetization` matches reality and `ogk validate` reports 0 errors.
- [ ] Retry remains instant; the retry test passes.
- [ ] No SDK or billing code was added without explicit human approval; no claims about integrations that don't exist.
