# Changelog

All notable changes are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/) (pre-1.0: minor versions may break APIs).

## [Unreleased]

## [0.1.0] - 2026-12-20

First public preview.

### Added
- Framework addon `addons/opengamekit`: `OGKEventBus`, `OGKStateMachine`, `OGKObjectPool`,
  `OGKDifficultyCurve`, `OGKHealth`, `OGKComboTracker`, `OGKHighScoreTable`, `OGKAchievements`,
  `OGKSaveStore` (versioned JSON, atomic writes, migrations), `OGKSettings`, `OGKAudioManager`,
  `OGKSfxSynth`, `OGKSceneManager`, `OGKOneFingerInput`, `OGKCameraShake2D`, `OGKLocale`,
  `OGKSafeAreaContainer`, `OGKThemeFactory`, `OGKUIKit`, `OGKSettingsPanel`, `OGKDebugOverlay`,
  `OGKPerfMonitor`, `OGKPlatform`, `OGKTestCase` + headless test runner + script checker,
  `OGK` service autoload, JSON schemas for game/mechanic specs.
- FOLDBACK example game: fold mechanic, arrows, gems/combo, shield, fair procedural panels,
  menu with autopilot attract mode, tutorial, HUD, pause, settings, results, achievements,
  local high scores, en/es/pt_BR, seed replay.
- `ogk` CLI: `init`, `doctor`, `context`, `validate`, `test`, `benchmark`, `build`,
  `scaffold mechanic|scene`, `docs`, `ai` (OpenAI Responses API + Codex CLI wrapper with
  budgets and usage ledger).
- 15 Codex skills in `.agents/skills`, `AGENTS.md`, documentation, CI workflow.
