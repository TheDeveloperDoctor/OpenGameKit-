"""Structured findings shared by validate/test/doctor, printable for humans or AI agents."""

from __future__ import annotations

import json
import sys
from dataclasses import asdict, dataclass, field
from typing import Any, Iterable

SEVERITIES = ("error", "warning", "info")


@dataclass(frozen=True)
class Finding:
    rule: str
    severity: str
    message: str
    file: str = ""
    line: int = 0
    hint: str = ""

    def location(self) -> str:
        if not self.file:
            return ""
        return f"{self.file}:{self.line}" if self.line else self.file


@dataclass
class Report:
    tool: str
    findings: list[Finding] = field(default_factory=list)
    data: dict[str, Any] = field(default_factory=dict)

    def add(self, finding: Finding) -> None:
        self.findings.append(finding)

    def extend(self, findings: Iterable[Finding]) -> None:
        self.findings.extend(findings)

    def count(self, severity: str) -> int:
        return sum(1 for f in self.findings if f.severity == severity)

    def ok(self, strict: bool = False) -> bool:
        return self.count("error") == 0 and (not strict or self.count("warning") == 0)

    def to_dict(self) -> dict[str, Any]:
        return {
            "tool": self.tool,
            "summary": {s: self.count(s) for s in SEVERITIES},
            "findings": [asdict(f) for f in self.findings],
            **self.data,
        }

    def print(self, as_json: bool, stream: Any = None) -> None:
        out = stream or sys.stdout
        if as_json:
            out.write(json.dumps(self.to_dict(), indent=2) + "\n")
            return
        for f in sorted(self.findings, key=lambda f: (SEVERITIES.index(f.severity), f.file, f.line)):
            loc = f" {f.location()}" if f.file else ""
            out.write(f"[{f.severity.upper()}] {f.rule}{loc}: {f.message}\n")
            if f.hint:
                out.write(f"    hint: {f.hint}\n")
        summary = ", ".join(f"{self.count(s)} {s}{'s' if self.count(s) != 1 else ''}" for s in SEVERITIES)
        out.write(f"{self.tool}: {summary}\n")
