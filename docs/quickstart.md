# Quickstart (about 5 minutes)

This gets you from nothing to playing FOLDBACK and creating your own game. The steps assume a
terminal. Windows users can use PowerShell; type `py -3` wherever you see `python3`.

You need:

- **Godot 4.4 or newer.** OpenGameKit is tested with Godot 4.7.2.
- **Python 3.10 or newer.** The CLI uses only the standard library, so `pip install` is not needed.
- **git**.

## 1. Clone

```bash
git clone https://github.com/TheDeveloperDoctor/OpenGameKit-.git OpenGameKit
cd OpenGameKit
```

## 2. Install Godot

Download Godot 4 (the standard build, not the .NET build) from <https://godotengine.org/download>.
Make sure the command `godot` works in a terminal. If your binary has another name or lives
elsewhere, point `OGK_GODOT` at it:

```bash
export OGK_GODOT="$HOME/Apps/Godot_v4.7.2-stable_linux.x86_64"     # Linux / macOS
```

```powershell
$env:OGK_GODOT = "C:\Tools\Godot\Godot_v4.7.2-stable_win64.exe"     # Windows PowerShell
```

[installation.md](installation.md) has the per-platform details.

## 3. Check your setup

```bash
python3 scripts/ogk.py doctor
```

Real output on a working Linux machine:

```text
 ✔ Python                 3.14.4
 ✔ Project                OpenGameKit (/home/doctor/Desktop/OpenGameKit)
 ✔ Godot                  4.7.2.stable at /home/doctor/.local/bin/godot
 ✔ Export templates       /home/doctor/.local/share/godot/export_templates/4.7.2.stable
 ✔ Import cache           present
 ✔ gdlint                 /home/doctor/.local/bin/gdlint
 ✔ codex                  /home/doctor/.local/bin/codex
 ✔ git                    /usr/bin/git
 ✔ OPENAI_API_KEY         not set (AI features stay off)
 ! Android SDK            not configured
   ↳ needed only for Android export; see docs/platforms.md
```

`!` lines are warnings and you can ignore them for now. Only `✘` lines (failures) block you.
On a fresh clone, **Import cache** shows `missing (fresh clone)`. That is expected, and the next
step fixes it.

## 4. Run the tests

```bash
python3 scripts/ogk.py test
```

```text
godot: 120/120 passed, 0 failed, 0 pending, 0 errors, 0 runtime script errors (3578 ms)
PASS — report: /home/doctor/Desktop/OpenGameKit/.ogk/reports/test.json
```

On the first run, `ogk test` also runs Godot's import step. Godot needs that step before it knows
about classes such as `OGKEventBus`. Without the import, a fresh clone fails with errors like
`Identifier "OGKEventBus" not declared in the current scope`. You can also import by hand:

```bash
godot --headless --path . --import
```

The test count grows as the project grows, so your number may differ.

## 5. Play

```bash
godot --path .
```

The game opens in a phone-shaped window. Tap or click to fold the highlighted panel. Enter or
Space works too. [examples/foldback/README.md](../examples/foldback/README.md) explains the rules.

To open the project in the editor instead, run `godot --path . -e`.

## 6. Create your own game

```bash
python3 scripts/ogk.py init ../my_game
cd ../my_game
python3 ../OpenGameKit/scripts/ogk.py test
godot --path .
```

`ogk init` copies the framework addon into the new project and adds a small "tap the target"
starter game, its tests, a design spec and an `AGENTS.md`. Real output:

```text
created /tmp/ogkdoc/my_game
next:
  cd /tmp/ogkdoc/my_game
  ogk test        # imports the project and runs the starter tests
  godot --path .  # play
```

The starter tests pass straight away (`godot: 3/3 passed`). Continue with
[tutorials/first-game.md](tutorials/first-game.md).

## Optional: install `ogk` as a command

Typing `python3 scripts/ogk.py` gets old. Install the CLI in editable mode with
[pipx](https://pipx.pypa.io/) so that `ogk` works from any folder:

```bash
pipx install -e tools/ogk_cli
ogk doctor
```

Do not use a plain `pip install` on Linux distributions that block it (PEP 668,
"externally-managed-environment"). Use pipx or a virtual environment instead. See
[troubleshooting.md](troubleshooting.md#pip-install-fails-with-externally-managed-environment).

The rest of the docs write `ogk <command>`. Without the install, that means
`python3 scripts/ogk.py <command>`, run from the repository root.

## Next steps

- [architecture.md](architecture.md): how the code is organised.
- [cli.md](cli.md): every command.
- [platforms.md](platforms.md): exporting to Web, desktop and Android.
