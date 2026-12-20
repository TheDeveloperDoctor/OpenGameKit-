"""Locating and running the Godot binary."""

from __future__ import annotations

import os
import platform
import re
import shutil
import subprocess
from dataclasses import dataclass
from pathlib import Path

ENV_VAR = "OGK_GODOT"
CANDIDATE_NAMES = ("godot", "godot4", "Godot", "godot.exe", "Godot.exe")
MAC_APP = Path("/Applications/Godot.app/Contents/MacOS/Godot")
VERSION_RE = re.compile(r"(\d+)\.(\d+)(?:\.(\d+))?\.(\w+)")
IMPORT_TIMEOUT_S = 600
SCRIPT_ERROR_RE = re.compile(r"^(SCRIPT ERROR|USER SCRIPT ERROR): (?P<message>.+)$")
ERROR_AT_RE = re.compile(r"^\s+at: (?P<where>.+)$")


class GodotError(Exception):
    """Raised when Godot cannot be found or run."""


@dataclass(frozen=True)
class GodotVersion:
    major: int
    minor: int
    patch: int
    status: str

    @property
    def short(self) -> str:
        return f"{self.major}.{self.minor}.{self.patch}"

    @property
    def template_dir_name(self) -> str:
        """Folder name Godot uses for export templates, e.g. '4.7.2.stable' ('4.3.stable' when patch is 0)."""
        base = f"{self.major}.{self.minor}" + (f".{self.patch}" if self.patch else "")
        return f"{base}.{self.status}"

    def at_least(self, required: str) -> bool:
        parts = [int(p) for p in required.split(".")] + [0, 0]
        return (self.major, self.minor, self.patch) >= tuple(parts[:3])


def find_godot() -> Path:
    """Godot binary from $OGK_GODOT, PATH, or the default macOS app location."""
    env = os.environ.get(ENV_VAR)
    if env:
        path = Path(env).expanduser()
        if path.is_file():
            return path
        raise GodotError(f"${ENV_VAR} points to {path}, which does not exist")
    for name in CANDIDATE_NAMES:
        found = shutil.which(name)
        if found:
            return Path(found)
    if MAC_APP.is_file():
        return MAC_APP
    raise GodotError(f"Godot 4 not found. Install it from https://godotengine.org/download and add it to PATH, or set ${ENV_VAR}.")


def parse_version(text: str) -> GodotVersion | None:
    match = VERSION_RE.search(text)
    if not match:
        return None
    major, minor, patch, status = match.groups()
    return GodotVersion(int(major), int(minor), int(patch or 0), status)


def godot_version(binary: Path) -> GodotVersion:
    result = subprocess.run([str(binary), "--version"], capture_output=True, text=True, timeout=60)
    version = parse_version(result.stdout.strip() or result.stderr.strip())
    if version is None:
        raise GodotError(f"could not parse Godot version from: {result.stdout!r}")
    return version


def run(binary: Path, project_root: Path, args: list[str], timeout: int) -> subprocess.CompletedProcess[str]:
    """Run Godot headless against a project; merges stderr into stdout."""
    cmd = [str(binary), "--headless", "--path", str(project_root), *args]
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout, stdin=subprocess.DEVNULL)
    except subprocess.TimeoutExpired as exc:
        raise GodotError(f"Godot timed out after {timeout}s: {' '.join(cmd)}") from exc


IMPORT_TRIGGER_SUFFIXES = (".gd", ".tscn", ".tres", ".csv", ".png", ".svg", ".wav", ".ogg")


def ensure_imported(binary: Path, project_root: Path, force: bool = False) -> subprocess.CompletedProcess[str] | None:
    """Run Godot's import step when the cache is missing (fresh clone), stale (a script or
    asset changed since, e.g. a new class_name from `ogk scaffold`), or when forced.
    Without it, new class_name scripts are unknown and dependent scripts fail to parse."""
    cache = project_root / ".godot" / "global_script_class_cache.cfg"
    if not force and cache.is_file() and not _newer_than(project_root, cache.stat().st_mtime):
        return None
    return run(binary, project_root, ["--import"], IMPORT_TIMEOUT_S)


def _newer_than(project_root: Path, mtime: float) -> bool:
    for dirpath, dirnames, filenames in os.walk(project_root):
        dirnames[:] = [d for d in dirnames if not d.startswith(".") and d not in ("build", "__pycache__")]
        for name in filenames:
            if name.endswith(IMPORT_TRIGGER_SUFFIXES) and os.path.getmtime(os.path.join(dirpath, name)) > mtime:
                return True
    return False


def script_errors(output: str) -> list[dict[str, str]]:
    """Extract 'SCRIPT ERROR' entries (message + location) from Godot output."""
    errors: list[dict[str, str]] = []
    lines = output.splitlines()
    for i, line in enumerate(lines):
        match = SCRIPT_ERROR_RE.match(line.strip())
        if not match:
            continue
        where = ""
        if i + 1 < len(lines):
            at = ERROR_AT_RE.match(lines[i + 1])
            if at:
                where = at.group("where")
        errors.append({"message": match.group("message"), "where": where})
    return errors


def export_templates_dir() -> Path:
    system = platform.system()
    if system == "Windows":
        return Path(os.environ.get("APPDATA", "")) / "Godot" / "export_templates"
    if system == "Darwin":
        return Path.home() / "Library" / "Application Support" / "Godot" / "export_templates"
    data_home = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local" / "share"))
    return data_home / "godot" / "export_templates"
