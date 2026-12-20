# Contributing to OpenGameKit

Thanks for helping. This project exists so that people with modest budgets and hardware can
ship good games. Keep that audience in mind: features must work offline, without paid services,
and on low-end phones.

## Setup (≈5 minutes)

1. Install [Godot 4.4+](https://godotengine.org/download) (CI uses 4.7.2) and Python 3.10+.
2. `python3 scripts/ogk.py doctor` — fix anything marked ✘.
3. `python3 scripts/ogk.py test --suite all` — everything should pass before you change anything.
4. Optional: `pip install pytest "gdtoolkit==4.*"` (in a venv/pipx) for the CLI tests and linting.

## Making a change

1. Open or comment on an issue first for anything bigger than a bug fix.
2. Read [AGENTS.md](AGENTS.md) — its engineering rules apply to humans too.
3. Branch from `main`. Keep PRs focused (one feature or fix).
4. Write tests: GDScript in `tests/godot/<area>/test_*.gd` (`OGKTestCase`), Python in `tests/cli/`.
   Bug fixes start with a failing test.
5. Before pushing:

   ```bash
   python3 scripts/ogk.py validate --godot
   python3 scripts/ogk.py test --suite all
   gdlint addons examples tests benchmarks
   gdformat --line-length 120 --check addons examples tests benchmarks
   python3 scripts/ogk.py docs --check     # run `ogk docs` if you changed addon doc comments
   ```

6. Update `CHANGELOG.md` (Unreleased) and docs for user-visible changes.

## Commit messages

```
<type>(<scope>): <summary>

What changed:
- ...

Why:
...
```

Types: `feat`, `fix`, `refactor`, `test`, `docs`, `chore`, `perf`, `security`.

## AI-assisted contributions

Welcome — this is an AI-native project. But **you** are responsible for every line: review it,
run the tests yourself, and never paste test results you did not observe. PRs with fabricated
output or invented APIs will be closed.

## Assets

Only permissively licensed assets (CC0, CC-BY, MIT, …). Record each one in
[assets/LICENSES.md](assets/LICENSES.md). Procedural is preferred.

## Where help is most useful

See [ROADMAP.md](ROADMAP.md). Good starting points: translations (`examples/foldback/i18n/strings.csv`),
new framework systems from the planned list, device benchmark reports, and new game templates.
