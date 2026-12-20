"""Task prompts for `ogk ai`. Each task = system instructions + how to build the input."""

from __future__ import annotations

import json
from dataclasses import dataclass
from pathlib import Path

BASE_INSTRUCTIONS = (
    "You are a senior Godot 4 engineer helping on an OpenGameKit project. "
    "Rules of this codebase: statically typed GDScript; gameplay rules in pure RefCounted classes, "
    "presentation in nodes; framework code in addons/opengamekit never references game code; "
    "every change needs headless tests (OGKTestCase) and must pass `ogk validate` and `ogk test`. "
    "Only reference classes, files and APIs that appear in the provided project context. "
    "If information is missing, say what is missing instead of guessing."
)


@dataclass(frozen=True)
class Task:
    name: str
    instructions: str
    needs_file: bool = False


TASKS: dict[str, Task] = {
    "ask": Task("ask", BASE_INSTRUCTIONS + " Answer the question concisely, citing file paths."),
    "explain": Task("explain", BASE_INSTRUCTIONS + " Explain the architecture: main systems, data flow, where to add new features."),
    "diagnose": Task("diagnose", BASE_INSTRUCTIONS + " The input contains a structured test or validation report. "
                     "For each failure: likely root cause, the file to change, and a minimal fix. Root causes, not symptoms.", True),
    "perf": Task("perf", BASE_INSTRUCTIONS + " The input contains an OGK benchmark report (CPU-only, headless). "
                 "Identify the costliest areas, what the numbers can and cannot tell us, and concrete optimisations for low-end phones.", True),
    "review": Task("review", BASE_INSTRUCTIONS + " Review the given file for bugs, typing gaps, per-frame waste and testability. "
                   "Propose a refactor as a unified diff when worthwhile.", True),
    "test": Task("test", BASE_INSTRUCTIONS + " Write OGKTestCase tests (extends OGKTestCase, methods test_*, assert_eq/assert_true/...) "
                 "covering happy path, edge cases and failures for the given file. Output only GDScript.", True),
    "spec": Task("spec", BASE_INSTRUCTIONS + " Produce a mechanic specification as a single JSON object that validates against the "
                 "provided JSON Schema. Rules must be individually testable sentences. Output only JSON."),
    "docs": Task("docs", BASE_INSTRUCTIONS + " Improve the `##` doc comments of the given file without changing code. Output the full file.", True),
}


def build_input(task: Task, context_md: str, question: str, file_path: Path | None, max_chars: int, schema: dict | None = None) -> str:
    parts = []
    if task.name == "spec" and schema is not None:
        parts.append("## Mechanic spec JSON Schema\n" + json.dumps(schema, indent=1))
    if file_path is not None:
        parts.append(f"## File: {file_path.name}\n" + file_path.read_text(encoding="utf-8"))
    if question:
        parts.append("## Request\n" + question)
    fixed = "\n\n".join(parts)
    budget = max(max_chars - len(fixed), 0)
    context = context_md if len(context_md) <= budget else context_md[:budget] + "\n…(context truncated)"
    return f"## Project context\n{context}\n\n{fixed}" if context else fixed
