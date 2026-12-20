---
name: ogk-release-prep
description: Prepare an OpenGameKit/FOLDBACK release - run the full verification gate, bump versions in plugin.cfg, pyproject.toml and ogk/__init__.py, update CHANGELOG.md, and export with `ogk build` using the Web, Linux, Windows and Android presets in export_presets.cfg. Covers what is and isn't configured (Android signing, iOS/macOS). Use when asked to cut a release, bump a version or produce builds; never publish without a human request.
---

# OGK release prep

## When to use
- "Prepare v0.2.0", "make release builds", "bump the version", "is this ready to ship?".
- Not for publishing to stores or creating GitHub releases. Do those only when a human explicitly asks (AGENTS.md §5).

## Facts (verified in the repo)
- Presets in `export_presets.cfg` (list them with `python3 scripts/ogk.py build`):
  | Preset | Platform | Output | Notes |
  |---|---|---|---|
  | `Web` | Web | `build/web/index.html` | `thread_support=false`, VRAM compression for desktop and mobile, no PWA |
  | `Linux` | Linux | `build/linux/foldback.x86_64` | x86_64, PCK embedded |
  | `Windows` | Windows Desktop | `build/windows/foldback.exe` | x86_64, PCK embedded, `modify_resources=false` |
  | `Android` | Android | `build/android/foldback.apk` | arm64-v8a + armeabi-v7a, `package/unique_name="org.opengamekit.foldback"`, no Gradle build, immersive |
- Every preset has `exclude_filter="tests/*, benchmarks/*"`. `build/` is git-ignored and `ogk build` adds `build/.gdignore`.
- **Android signing is not configured in the repo.** There is no keystore and no credentials (`*.keystore`, `*.jks` and `export_credentials.cfg` are git-ignored on purpose). Release export needs the Android SDK (`ogk doctor` checks `ANDROID_HOME`/`ANDROID_SDK_ROOT`), a debug or release keystore set in Godot's Editor Settings / the preset's keystore fields, and version code/name set in the Android preset in the editor.
- **iOS and macOS have no presets.** `game.json` lists them as target platforms, but exporting needs a Mac with Xcode, an Apple Developer account, and signing/provisioning configured in the Godot editor. None of that is in the repo.
- Export templates matching the Godot version must be installed. `ogk build` checks and prints the install hint (Editor → Manage Export Templates).
- Version strings live in three places, all `0.1.0` today:
  `addons/opengamekit/plugin.cfg` (`version="0.1.0"`), `tools/ogk_cli/pyproject.toml` (`version = "0.1.0"`), `tools/ogk_cli/ogk/__init__.py` (`__version__ = "0.1.0"`, shown by `ogk --version`).
- `CHANGELOG.md` follows Keep a Changelog: an `## [Unreleased]` section on top, then `## [0.1.0] - 2026-12-20`.
- Platform setup details (Android SDK, JDK, keystore; iOS/macOS status) are in `docs/platforms.md`.

## Workflow
1. **Gate.** All must pass, and quote the real output lines:
   ```bash
   python3 scripts/ogk.py doctor
   python3 scripts/ogk.py validate --godot --strict
   python3 scripts/ogk.py test
   python3 scripts/ogk.py docs --check
   python3 scripts/ogk.py benchmark --compare benchmarks/results/<latest>.json
   ```
   Also run `python3 scripts/ogk.py test --suite all` to add the CLI's pytest suite in `tests/cli`. It needs pytest: `pip install -e "tools/ogk_cli[dev]"` inside a venv.
2. **Version.** Choose the SemVer bump from the changelog (breaking framework API → major, or minor while 0.x; features → minor; fixes → patch). Update all three version strings identically.
3. **Changelog.** Move `## [Unreleased]` entries under a new `## [x.y.z] - YYYY-MM-DD` heading. Keep an empty `## [Unreleased]` on top. Call out seed-replay or save-format changes (`OGK.SAVE_VERSION`, migrations via `OGKSaveStore.add_migration`).
4. **Build** what the environment supports:
   ```bash
   python3 scripts/ogk.py build Web
   python3 scripts/ogk.py build Linux
   python3 scripts/ogk.py build Windows
   python3 scripts/ogk.py build Android      # only with SDK + keystore configured
   python3 scripts/ogk.py build Web --debug  # debug export for testing
   ```
   Each success prints `exported <preset> → <path> (<size> MB in <dir>)`. Record sizes. On failure the last 4000 chars of Godot output are printed.
5. **Smoke test** each artifact you produced: launch, play a run, die, retry, pause, open settings. A Web build must be served over HTTP (not `file://`). Say which platforms were smoke-tested and which were only exported.
6. **Stop.** Hand back the summary. Do not tag, push, upload or publish unless asked.

## Implementation standards
- Never commit keystores, passwords or `export_credentials.cfg`. Signing secrets stay in the editor or environment.
- Don't edit `docs/api/` by hand; regenerate it with `ogk docs` if the check fails.
- A failed or skipped platform is reported as such, never as "done".

## Examples
Version locations to change together:
```
addons/opengamekit/plugin.cfg         version="0.1.0"
tools/ogk_cli/pyproject.toml          version = "0.1.0"
tools/ogk_cli/ogk/__init__.py         __version__ = "0.1.0"
```
Preset listing (real output of `python3 scripts/ogk.py build`):
```
Web          platform=Web        → build/web/index.html
Linux        platform=Linux      → build/linux/foldback.x86_64
Windows      platform=Windows Desktop → build/windows/foldback.exe
Android      platform=Android    → build/android/foldback.apk
```

## Completion criteria
- [ ] validate (0 errors, `--strict`), test, docs --check and benchmark compare all pass, with real output quoted.
- [ ] All three version strings match; `CHANGELOG.md` has the dated release section.
- [ ] Builds exported for every configured preset the environment supports; sizes recorded; skipped presets explained (Android signing, missing templates).
- [ ] Smoke-test status reported per platform; iOS/macOS stated as not configured.
- [ ] Nothing pushed, tagged or published without an explicit human request.
