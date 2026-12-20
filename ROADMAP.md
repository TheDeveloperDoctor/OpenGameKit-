# Roadmap

This roadmap is honest about status. Each item carries one of three labels:

- ✅ **Implemented**: in the repository, tested, and used by FOLDBACK or the CLI.
- 🧪 **Experimental**: in the repository, but the API may change or it has not been verified on all targets.
- 📋 **Planned**: not started. Help is welcome.

The months below are a plan for a volunteer project, not a promise.

## Month 1: Core framework and playable demo (current: v0.1.0)

| Item | Status |
|---|---|
| Event bus, state machine, object pool, difficulty curve | ✅ |
| Health and shield, combo tracker, high scores, achievements | ✅ |
| Versioned JSON save with atomic writes and migrations; typed settings | ✅ |
| Audio manager plus procedural SFX synth | ✅ |
| Scene manager (fade, threaded loading, loading label) | ✅ |
| One-finger input (touch, mouse and keyboard, with emulated-mouse dedupe) | ✅ |
| 2D camera shake, safe areas, theme factory, UI kit, generated settings panel | ✅ |
| Debug overlay, perf monitor, platform helpers | ✅ |
| Localization (CSV via TranslationServer; en, es, pt_BR in FOLDBACK) | ✅ |
| FOLDBACK complete game loop | ✅ |
| Web and Linux exports | ✅ verified locally |
| Windows export | 🧪 preset exists, not yet verified |
| Android export | 🧪 preset exists; needs SDK and keystore setup, not yet verified on a device |
| iOS / macOS export | 📋 needs presets and Apple signing documentation |

## Month 2: AI-native development tooling

| Item | Status |
|---|---|
| `ogk context` / `validate` / `test` / `benchmark` / `build` / `scaffold` / `docs` / `init` / `doctor` | ✅ |
| Machine-readable game and mechanic specs with cross-validation | ✅ |
| Structured JSON reports for agents (tests, validation, benchmarks) | ✅ |
| 15 Codex skills and `AGENTS.md` | ✅ |
| `ogk ai` (Responses API, budgets, ledger, dry run) | 🧪 unit-tested with a fake transport; not yet exercised against the live API in CI |
| `ogk ai codex` wrapper | 🧪 |
| Input-replay recording (record taps and timings, replay in tests) | 📋 |
| Screenshot regression tests for UI (rendering in CI) | 📋 |
| `ogk validate` rule for per-frame allocations and `_process` without need | 📋 |

## Month 3: Mobile optimization and reusable game systems

| Item | Status |
|---|---|
| On-device benchmark guide and community results table | 📋 |
| Inventory, collectibles and power-up framework (generalising FOLDBACK's shield) | 📋 |
| Checkpoint and respawn system | 📋 |
| Procedural level-generation helpers (seeded weighted tables, fairness checking pattern) | 📋 |
| NPC behaviour (small FSM/utility AI built on `OGKStateMachine`) | 📋 |
| 2D platformer character controller | 📋 |
| 3D character controller and camera rig (Jolt-compatible) | 📋 |
| Music manager with crossfades | 📋 |
| Haptics patterns and battery-aware frame limiting | 📋 |

## Month 4: Additional game templates

| Item | Status |
|---|---|
| `ogk init` starter (tap target game) | ✅ |
| Endless runner template | 📋 |
| Puzzle (grid/match) template | 📋 |
| Top-down arena template | 📋 |
| `ogk init --template <name>` | 📋 |

## Month 5: Developer experience and community

| Item | Status |
|---|---|
| Quick start, architecture, CLI, testing and troubleshooting docs | ✅ |
| Generated API reference (`ogk docs`) | ✅ |
| Video walkthrough (low-bandwidth friendly) | 📋 |
| Translations of the docs (Spanish, Portuguese, Urdu, Hindi, Bahasa, Swahili…) | 📋 |
| Editor plugin dock: run `ogk` commands from the Godot editor | 📋 |
| Godot Asset Library submission | 📋 |

## Month 6: Stable release

| Item | Status |
|---|---|
| API freeze and deprecation policy | 📋 |
| Verified exports on Android, iOS, Web, Windows, macOS and Linux | 📋 |
| Minimum-spec device benchmark (≥60 FPS target) | 📋 |
| v1.0.0 | 📋 |

## Known limitations (v0.1.0)

- Godot 4.7.2 is the only engine version tested. 4.4+ is expected to work but has not been verified.
- Benchmarks are CPU-only headless measurements on one laptop. There are no on-device numbers yet.
- When tests run headless, Godot reports one leaked `AudioStreamPlaybackWAV` at exit. It is harmless,
  but we have not yet found the cause.
- The FOLDBACK UI uses Godot's default font, which only covers Latin scripts.
