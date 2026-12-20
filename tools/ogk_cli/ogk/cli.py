"""`ogk` entry point. Each command module exposes register(subparsers)."""

from __future__ import annotations

import argparse
import sys
from types import ModuleType

from ogk import __version__
from ogk.commands import ai, benchmark, build, context, docs, doctor, init, scaffold, test, validate
from ogk.godot import GodotError
from ogk.project import ProjectError

COMMANDS: tuple[ModuleType, ...] = (init, doctor, context, validate, test, benchmark, build, scaffold, docs, ai)


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="ogk",
        description="OpenGameKit: AI-native tooling for Godot 4 games. Works fully offline; AI features are optional.",
    )
    parser.add_argument("--version", action="version", version=f"ogk {__version__}")
    sub = parser.add_subparsers(dest="command", required=True, metavar="<command>")
    for module in COMMANDS:
        module.register(sub)
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    try:
        return int(args.handler(args))
    except (ProjectError, GodotError) as exc:
        print(f"ogk: error: {exc}", file=sys.stderr)
        return 2
    except KeyboardInterrupt:
        return 130


if __name__ == "__main__":
    raise SystemExit(main())
