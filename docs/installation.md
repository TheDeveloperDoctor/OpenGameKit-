# Installation

OpenGameKit needs three tools on your development machine. All of them are free.

| Tool | Version | Why |
|---|---|---|
| Godot | 4.4 or newer (tested: 4.7.2) | runs the game, tests, benchmarks and exports |
| Python | 3.10 or newer | runs the `ogk` CLI (standard library only) |
| git | any recent | cloning and version control |

Optional extras: export templates (only for `ogk build`), `gdlint` (a GDScript linter), the Codex CLI
and an Android SDK. `ogk doctor` checks all of them.

Use the **standard** Godot build. The .NET (C#) build is not needed; all OpenGameKit code is GDScript.

## How `ogk` finds Godot

This is the order the CLI follows (from `tools/ogk_cli/ogk/godot.py`):

1. The `OGK_GODOT` environment variable, if it is set. If the file it points to does not exist,
   `ogk` stops with `$OGK_GODOT points to ..., which does not exist`.
2. The first of `godot`, `godot4`, `Godot`, `godot.exe`, `Godot.exe` found on your `PATH`.
3. On macOS only: `/Applications/Godot.app/Contents/MacOS/Godot`.

If none of these is found, commands that need Godot exit with code 2:

```text
ogk: error: Godot 4 not found. Install it from https://godotengine.org/download and add it to PATH, or set $OGK_GODOT.
```

## Linux

1. Download the Linux build from <https://godotengine.org/download> and unzip it.
2. Put it on your `PATH` under the name `godot`. A symlink in `~/.local/bin` works well:

   ```bash
   mkdir -p ~/.local/bin
   ln -s ~/Apps/Godot_v4.7.2-stable_linux.x86_64 ~/.local/bin/godot
   godot --version          # 4.7.2.stable.official...
   ```

   Make sure `~/.local/bin` is on your `PATH` (it usually is on Ubuntu, Debian and Fedora).
3. Python 3.10+ is usually installed already: `python3 --version`.

## macOS

1. Download Godot and move `Godot.app` into `/Applications`. `ogk` finds it there automatically.
2. To use `godot` in a terminal too, add an alias to `~/.zshrc`:

   ```bash
   alias godot="/Applications/Godot.app/Contents/MacOS/Godot"
   ```

   An alias only works in your shell. `ogk` itself relies on the `/Applications` path or `OGK_GODOT`.
3. Install Python 3.10+ from <https://www.python.org/downloads/> or with Homebrew (`brew install python`).
   Older macOS versions may come with an older `python3`, so check `python3 --version`.

The maintainers have not verified the macOS development setup. Please report problems.

## Windows

1. Download the Windows build of Godot and unzip it, for example to `C:\Tools\Godot\`.
2. Either rename the executable to `godot.exe` and add its folder to your `PATH`, or set `OGK_GODOT`:

   ```powershell
   # current session
   $env:OGK_GODOT = "C:\Tools\Godot\Godot_v4.7.2-stable_win64.exe"
   # permanently, for your user account
   setx OGK_GODOT "C:\Tools\Godot\Godot_v4.7.2-stable_win64.exe"
   ```

3. Install Python 3.10+ from <https://www.python.org/downloads/>. Run the CLI with the `py` launcher:

   ```powershell
   py -3 scripts\ogk.py doctor
   ```

The maintainers have not verified the Windows development setup. Please report problems.

## Export templates

`ogk build` (exporting) needs Godot's export templates for your exact Godot version. Nothing else
needs them: tests, validation and benchmarks all work without templates.

To install them:

1. Open any project in the Godot editor (for example `godot --path . -e`).
2. Go to **Editor → Manage Export Templates → Download and Install**.

On a slow or metered connection, you can download the templates file (`.tpz`) once from
<https://godotengine.org/download>. Then use **Install from File** in the same dialog.

`ogk doctor` looks for the templates in Godot's standard folder:

| OS | Folder |
|---|---|
| Linux | `~/.local/share/godot/export_templates/<version>` (or under `$XDG_DATA_HOME`) |
| macOS | `~/Library/Application Support/Godot/export_templates/<version>` |
| Windows | `%APPDATA%\Godot\export_templates\<version>` |

`<version>` looks like `4.7.2.stable`. For a `.0` release, Godot leaves out the patch number, as in
`4.3.stable`.

## Optional: install the CLI as `ogk`

```bash
pipx install -e tools/ogk_cli        # recommended
# or, inside a virtual environment:
python3 -m venv .venv
. .venv/bin/activate                 # Windows: .venv\Scripts\activate
pip install -e "tools/ogk_cli[dev]"  # [dev] also installs pytest for the CLI tests
```

`.venv/` is already in `.gitignore`.

## Optional tools

| Tool | Install | Used for |
|---|---|---|
| gdlint | `pip install 'gdtoolkit==4.*'` (use pipx or a venv) | extra GDScript style linting; `ogk` does not need it |
| Codex CLI | `npm install -g @openai/codex` | `ogk ai codex`; see [codex.md](codex.md) |
| Android SDK | see [platforms.md](platforms.md#android) | Android export only |

## Tips for low-RAM or older machines

OpenGameKit is meant to run on modest hardware. These habits help:

- **Close the editor while you run tests.** `ogk test`, `ogk validate --godot` and `ogk benchmark`
  start their own headless Godot process. Running them with the editor open means two copies of
  Godot in memory.
- **Use `ogk validate` without `--godot` while you work.** It is pure Python, does not start Godot
  and finishes in about a second. Keep `--godot` for a final check.
- **Run only the tests you are working on:** `ogk test --filter test_foldback_sim`.
- **Play without the editor:** `godot --path .` uses far less memory than the editor.
- **The project uses the GL Compatibility renderer** (OpenGL 3.3 / OpenGL ES 3.0 / WebGL 2). The
  editor uses the project's renderer, so it also runs on older integrated GPUs that cannot run
  Vulkan. See [ADR 0002](decisions/0002-gl-compatibility-renderer.md).
- **Keep exports out of the import scan.** `ogk build` writes into `build/`, which has a `.gdignore`
  file so Godot does not import the exported files back as assets.

Next: [platforms.md](platforms.md) for exporting, or [quickstart.md](quickstart.md) to run the demo.
