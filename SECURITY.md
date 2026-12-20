# Security policy

## Supported versions

Only the latest release and `main` receive fixes while the project is pre-1.0.

## Reporting a vulnerability

Please **do not open a public issue**. Use GitHub's private advisory form:
<https://github.com/TheDeveloperDoctor/OpenGameKit-/security/advisories/new>.
Include affected files/commands, impact, and reproduction steps. Expect an acknowledgement
within 7 days.

## Scope notes

- **Save files** are JSON parsed with `JSON.parse()`; we deliberately avoid `str_to_var`/`bytes_to_var`
  on player-editable data because those can construct objects.
- **API keys**: `ogk ai` reads `OPENAI_API_KEY` from the environment only and refuses config
  files that look like they contain a key. `.ogk/` (usage ledger, reports) is git-ignored.
- **Codex integration**: `ogk ai codex` runs Codex read-only by default; `--write` opts into the
  `workspace-write` sandbox. Review agent changes before committing.
- **Exports**: signing keys/keystores must never be committed (`.gitignore` covers `*.keystore`, `*.jks`,
  `export_credentials.cfg`).
