# Platforms and exports

FOLDBACK is designed for phones (a 720×1280 portrait base viewport with touch input). It also runs on
desktop and in the browser. This page lists what has really been tested.

## Status

| Target | Preset in `export_presets.cfg` | Status |
|---|---|---|
| Web | `Web` → `build/web/index.html` | **Verified working.** The game data (`index.pck`) is about 160 KB |
| Linux | `Linux` → `build/linux/foldback.x86_64` | **Verified working** |
| Windows | `Windows` → `build/windows/foldback.exe` | Preset exists, **not verified** |
| Android | `Android` → `build/android/foldback.apk` | Preset exists, **not verified**. Needs the SDK, a JDK and a keystore set up in the editor |
| iOS | none | **Not set up.** Needs a Mac, Xcode and an Apple developer account for signing |
| macOS | none | **Not set up.** Needs Xcode and signing / notarisation |

The game spec (`examples/foldback/design/game.json`) lists all six platforms as *targets*. That is
the design goal, not a statement that every target has been tested. Planned work is tracked in
[ROADMAP.md](../ROADMAP.md).

All presets leave out `tests/*` and `benchmarks/*` (`exclude_filter`), so test code never ships.

## Exporting with `ogk build`

```bash
ogk build              # list presets
ogk build Web          # release export to the preset's path
ogk build Web --debug  # debug export
ogk build Linux --out /tmp/foldback/foldback.x86_64
```

`ogk build` with no arguments lists the presets:

```text
Web          platform=Web        → build/web/index.html
Linux        platform=Linux      → build/linux/foldback.x86_64
Windows      platform=Windows Desktop → build/windows/foldback.exe
Android      platform=Android    → build/android/foldback.apk
```

Before exporting, `ogk build` checks that the export templates for your Godot version are installed.
If they are missing, it stops with exit code 2 and tells you how to install them (see
[installation.md](installation.md#export-templates)). It also runs the import step if needed, and
adds a `.gdignore` file to the top output folder inside the project so Godot does not import the
exported files back in.

You can also export from the editor (**Project → Export**) or call Godot directly:

```bash
godot --headless --path . --export-release Web build/web/index.html
```

## Web

The preset uses `variant/thread_support=false` (a single-threaded build). This means the game
does **not** need the special cross-origin isolation headers that threaded Godot web builds need,
so it works on ordinary static hosting (itch.io, GitHub Pages and similar).

Measured sizes of a release export made with Godot 4.7.2:

| File | Size |
|---|---|
| `index.pck` (all game data) | 162,204 bytes (about 160 KB) |
| `index.wasm` (the Godot engine) | 39,514,754 bytes (about 39.5 MB, before compression) |
| whole `build/web/` folder | about 39 MB |

Almost all of the download is the engine, not the game. Most web hosts compress `.wasm` files when
they send them, which makes the transfer much smaller. We have not measured the compressed size.

**Test locally with an HTTP server.** Opening `index.html` straight from disk (`file://`) does not
work, because browsers block what the page needs. Serve the folder instead:

```bash
python3 -m http.server 8000 --directory build/web
# then open http://localhost:8000
```

## Linux and Windows

Both desktop presets embed the game data in the executable (`binary_format/embed_pck=true`), so
you ship one file. The Linux release export made with Godot 4.7.2 is about 74 MB (73,699,464 bytes),
and almost all of that is the engine.

The Windows preset sets `application/modify_resources=false`. With that setting Godot does not try
to change the `.exe` icon or version info, which would need extra tools. Nobody has tested the
Windows export yet, so please report results.

## Android

The preset builds an APK for `armeabi-v7a` and `arm64-v8a` without a Gradle build
(`gradle_build/use_gradle_build=false`), with package name `org.opengamekit.foldback` and immersive
(fullscreen) mode. **This preset has not been tested on a device yet.**

What you need to set up first:

1. **Android SDK.** Install it with Android Studio or the command line tools. `ogk doctor` reports
   it as configured when `ANDROID_HOME` or `ANDROID_SDK_ROOT` is set.
2. **A JDK.** Use the version the Godot Android export documentation lists for your Godot version.
3. **Editor settings.** In Godot, open **Editor → Editor Settings → Export → Android** and set the
   Android SDK path and Java SDK path.
4. **A keystore.** A debug keystore is enough for testing on your own phone. For a store release,
   create a release keystore and enter it in the preset's options. Keep it **out of git**:
   `.gitignore` already ignores `*.keystore`, `*.jks` and `export_credentials.cfg`.
5. Then run `ogk build Android` or export from **Project → Export**.

For a Play Store release you will probably also need an AAB (App Bundle) instead of an APK, which
needs the Gradle build. That is not set up in this repository.

## iOS and macOS

There is no iOS or macOS preset yet. Both need a Mac with Xcode, and you need Apple signing for
devices and for distribution. The framework code has no platform-specific parts that should block
these targets: `OGKPlatform` uses Godot's feature tags, and safe-area insets come from
`DisplayServer`. But nobody has tested them yet. See [ROADMAP.md](../ROADMAP.md).

## Mobile behaviour already in the framework

These are implemented and tested headlessly, but have not been checked on real phones yet:

- **Safe areas:** `OGKSafeAreaContainer` keeps UI clear of notches using
  `OGKPlatform.safe_area_insets()`. The insets are zero on desktop and web.
- **Haptics:** `OGK.haptic(ms)` vibrates only on mobile or web builds, and only if the player has
  the Vibration setting on.
- **Touch input:** `OGKOneFingerInput` ignores mouse events that the OS creates from touches, so a
  single tap is never counted twice.
- **Pausing:** the save is written when the app is paused (`NOTIFICATION_APPLICATION_PAUSED`) or
  closed. FOLDBACK also pauses the run when the window loses focus.

To measure performance on a real phone, see [benchmarks.md](benchmarks.md#measuring-on-a-real-phone).
