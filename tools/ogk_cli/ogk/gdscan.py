"""Lightweight, regex-based GDScript scanner.

Not a full parser: it extracts the declarations agents and validators need
(class_name, extends, signals, functions, variables, doc comments) in O(lines).
Godot itself remains the source of truth for parse errors (`ogk validate --godot`).
"""

from __future__ import annotations

import re
from dataclasses import dataclass, field
from pathlib import Path

CLASS_NAME_RE = re.compile(r"^class_name\s+(\w+)")
EXTENDS_RE = re.compile(r"^extends\s+(.+?)\s*$")
SIGNAL_RE = re.compile(r"^signal\s+(\w+)\s*(\(.*\))?")
FUNC_RE = re.compile(r"^(?P<static>static\s+)?func\s+(?P<name>\w+)\s*\((?P<params>.*?)\)\s*(?P<ret>->\s*[^:]+)?:")
FUNC_START_RE = re.compile(r"^(static\s+)?func\s+\w+\s*\(")
VAR_RE = re.compile(r"^(?P<prefix>(?:@\w+(?:\([^)]*\))?\s+)*)(?P<static>static\s+)?var\s+(?P<name>\w+)\s*(?P<rest>.*)$")
CONST_RE = re.compile(r"^const\s+(\w+)")
INNER_CLASS_RE = re.compile(r"^class\s+(\w+)")
IGNORE_RE = re.compile(r"#\s*ogk-ignore:\s*([A-Z]+\d+(?:\s*,\s*[A-Z]+\d+)*)")
RES_PATH_RE = re.compile(r"[\"'](res://[^\"']+)[\"']")


@dataclass
class Param:
    name: str
    typed: bool


@dataclass
class Func:
    name: str
    line: int
    params: list[Param]
    returns: str | None
    static: bool
    doc: str = ""

    @property
    def public(self) -> bool:
        return not self.name.startswith("_")

    def signature(self) -> str:
        return f"{'static ' if self.static else ''}func {self.name}({self._params_text}){' -> ' + self.returns if self.returns else ''}"

    _params_text: str = ""


@dataclass
class Var:
    name: str
    line: int
    typed: bool
    exported: bool
    declared_type: str
    member: bool


@dataclass
class ScriptInfo:
    path: Path
    class_name: str | None = None
    extends: str | None = None
    doc: str = ""
    signals: list[str] = field(default_factory=list)
    funcs: list[Func] = field(default_factory=list)
    vars: list[Var] = field(default_factory=list)
    consts: list[str] = field(default_factory=list)
    res_paths: list[tuple[int, str]] = field(default_factory=list)
    ignores: dict[int, set[str]] = field(default_factory=dict)
    line_count: int = 0

    def summary(self) -> str:
        """First paragraph of the class doc comment, on one line."""
        return first_paragraph(self.doc)

    def ignored(self, line: int, rule: str) -> bool:
        return rule in self.ignores.get(line, set()) or rule in self.ignores.get(0, set())


def first_paragraph(doc: str) -> str:
    para: list[str] = []
    for line in doc.split("\n"):
        if not line.strip():
            break
        para.append(line.strip())
    return " ".join(para)


def _split_params(text: str) -> list[str]:
    parts, depth, current = [], 0, []
    for ch in text:
        if ch in "([{":
            depth += 1
        elif ch in ")]}":
            depth -= 1
        if ch == "," and depth == 0:
            parts.append("".join(current))
            current = []
        else:
            current.append(ch)
    if "".join(current).strip():
        parts.append("".join(current))
    return [p.strip() for p in parts if p.strip()]


def _parse_param(text: str) -> Param:
    name = re.split(r"[:=\s]", text, maxsplit=1)[0]
    typed = ":" in text.split("=", 1)[0] or ":=" in text
    return Param(name=name, typed=typed)


def _join_signature(lines: list[str], start: int) -> tuple[str, int]:
    """Function signatures may span lines; join until the closing ':'."""
    text, i = lines[start].rstrip(), start
    while not re.search(r"\)\s*(->\s*[^:]+)?:\s*(#.*)?$", text) and i + 1 < len(lines) and i - start < 20:
        i += 1
        text += " " + lines[i].strip()
    return text, i


def scan_text(path: Path, text: str) -> ScriptInfo:
    info = ScriptInfo(path=path)
    lines = text.splitlines()
    info.line_count = len(lines)
    doc: list[str] = []
    class_doc_open = True
    inner_class_indent: int | None = None
    i = 0
    while i < len(lines):
        raw, lineno = lines[i], i + 1
        stripped = raw.strip()
        indent = len(raw) - len(raw.lstrip("\t "))
        _collect_ignores(info, raw, stripped, lineno)
        if not stripped.startswith("#"):
            info.res_paths.extend((lineno, m.group(1)) for m in RES_PATH_RE.finditer(raw))
        if stripped.startswith("##"):
            doc.append(stripped[2:].strip())
            i += 1
            continue
        if not stripped:
            if doc and class_doc_open and info.extends:
                info.doc, class_doc_open = "\n".join(doc), False
            doc = []
            i += 1
            continue
        if inner_class_indent is not None and indent <= inner_class_indent:
            inner_class_indent = None
        if inner_class_indent is not None or indent > 0 or stripped.startswith("#"):
            i += 1
            continue
        is_header = stripped.startswith(("class_name", "extends", "@tool", "@icon"))
        if not is_header and class_doc_open and doc and not FUNC_START_RE.match(stripped):
            info.doc, class_doc_open, doc = "\n".join(doc), False, []
        if not is_header and not stripped.startswith("@"):
            class_doc_open = False
        i = _scan_statement(info, lines, i, stripped, doc)
        if (m := INNER_CLASS_RE.match(stripped)):
            inner_class_indent = indent
        if not stripped.startswith("@") or VAR_RE.match(stripped):
            doc = []
        i += 1
    return info


def _collect_ignores(info: ScriptInfo, raw: str, stripped: str, lineno: int) -> None:
    ignore = IGNORE_RE.search(raw)
    if not ignore:
        return
    rules = {r.strip() for r in ignore.group(1).split(",") if r.strip()}
    target = 0 if stripped.startswith("#") and lineno <= 3 else lineno
    info.ignores.setdefault(target, set()).update(rules)


def _scan_statement(info: ScriptInfo, lines: list[str], i: int, stripped: str, doc: list[str]) -> int:
    """Records a top-level declaration; returns the last line index it consumed."""
    lineno = i + 1
    if (m := CLASS_NAME_RE.match(stripped)):
        info.class_name = m.group(1)
    elif (m := EXTENDS_RE.match(stripped)):
        info.extends = m.group(1)
    elif (m := SIGNAL_RE.match(stripped)):
        info.signals.append(m.group(1) + (m.group(2) or ""))
    elif (m := CONST_RE.match(stripped)):
        info.consts.append(m.group(1))
    elif FUNC_START_RE.match(stripped):
        joined, end = _join_signature(lines, i)
        fm = FUNC_RE.match(joined.strip())
        if fm:
            params_text = fm.group("params")
            func = Func(
                name=fm.group("name"), line=lineno,
                params=[_parse_param(p) for p in _split_params(params_text)],
                returns=fm.group("ret")[2:].strip() if fm.group("ret") else None,
                static=bool(fm.group("static")), doc="\n".join(doc),
            )
            func._params_text = params_text.strip()
            info.funcs.append(func)
        return end
    elif (m := VAR_RE.match(stripped)):
        rest = m.group("rest")
        declared = ""
        if rest.startswith(":") and not rest.startswith(":="):
            declared = re.split(r"[=\s]", rest[1:].strip(), maxsplit=1)[0]
        info.vars.append(Var(
            name=m.group("name"), line=lineno, typed=rest.startswith(":"),
            exported="@export" in m.group("prefix"), declared_type=declared, member=True,
        ))
    return i


def scan_file(path: Path) -> ScriptInfo:
    return scan_text(path, path.read_text(encoding="utf-8"))


def iter_scripts(roots: list[Path]) -> list[Path]:
    """All .gd files under roots, skipping hidden dirs and dirs with .gdignore."""
    found: list[Path] = []
    for root in roots:
        if not root.exists():
            continue
        for path in sorted(root.rglob("*.gd")):
            rel_parts = path.relative_to(root).parts
            if any(p.startswith(".") for p in rel_parts):
                continue
            if any((root.joinpath(*rel_parts[:k]) / ".gdignore").exists() for k in range(len(rel_parts))):
                continue
            found.append(path)
    return found
