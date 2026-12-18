#!/usr/bin/env python3
"""Combine the per-question grading parts into one grade.json / grade.md.

usage: python3 tools/combine.py <parts dir> <answer.md> <out dir>

parts dir may contain Q10-grade.json, Q14-grade.json (DeepSWE reports) and
lean_grade.json (Q12, Q13). A missing part is reported as "ungraded", never 0.
"""
from __future__ import annotations

import hashlib
import json
import os
import re
import sys
from datetime import datetime, timezone
from pathlib import Path


def load(path: Path):
    try:
        return json.loads(path.read_text())
    except (OSError, ValueError):
        return None


def main() -> None:
    parts, answer, out = map(Path, sys.argv[1:4])
    out.mkdir(parents=True, exist_ok=True)
    questions: dict[str, dict] = {}

    for q in ("Q10", "Q14"):
        g = load(parts / f"{q}-grade.json")
        if not g or g.get("status") == "infrastructure_error":
            questions[q] = {"status": "ungraded", "detail": g}
            continue
        questions[q] = {
            "status": "graded",
            "partial": g.get("partial"),
            "strict_pass": g.get("strict_pass"),
            "detail": g,
        }

    lean = load(parts / "lean_grade.json")
    for q in ("Q12", "Q13"):
        r = (lean or {}).get(q)
        if not r:
            questions[q] = {"status": "ungraded"}
            continue
        blocked = [s["id"] for s in r["steps"] if s["status"] == "environment_blocked"]
        questions[q] = {
            "status": "partially_ungraded" if blocked else "graded",
            "score": r["score"],
            "partial": r["score"] / 100,
            "strict_pass": 1 if r["strict_pass"] else 0,
            "passed_steps": r["passed_steps"],
            "answered_steps": r["answered_steps"],
            "total_steps": r["total_steps"],
            "environment_blocked_steps": blocked,
            "steps": [{k: s.get(k) for k in ("id", "points", "status", "earned", "error")} for s in r["steps"]],
            "assembly_error": r.get("assembly_error"),
        }

    present = set(re.findall(r"^## Question (\d+)$",answer.read_text(),re.M))
    for key in questions:
        if key[1:] not in present:
            questions[key] = {"status": "not_submitted"}
    report = {
        "graded_at_utc": datetime.now(timezone.utc).isoformat(),
        "repository": os.environ.get("GITHUB_REPOSITORY", "local"),
        "workflow_url": os.environ.get("WORKFLOW_URL"),
        "grader_commit": os.environ.get("GRADER_COMMIT"),
        "submission_commit": os.environ.get("SUBMISSION_COMMIT"),
        "answer_sha256": hashlib.sha256(answer.read_bytes()).hexdigest() if answer.is_file() else None,
        "questions": questions,
    }
    (out / "grade.json").write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n")

    lines = ["# Grading result", "", "| Q | Status | Partial | Strict | Notes |", "|---|---|---:|---:|---|"]
    for q in ("Q10", "Q12", "Q13", "Q14"):
        r = questions[q]
        p = r.get("partial")
        note = ""
        if "passed_steps" in r:
            note = f'{r["score"]}/100, passed {r["passed_steps"]}/{r["total_steps"]} parts'
        elif r.get("detail"):
            d = r["detail"]
            note = f'feature {d.get("f2p_passed")}/{d.get("f2p_total")}, regression {d.get("p2p_passed")}/{d.get("p2p_total")}'
            if d.get("weighted_feature_partial") is not None:
                note += f', weighted feature {d["weighted_feature_partial"]:.4f}'
        lines.append(f'| {q} | {r["status"]} | {"" if p is None else f"{p:.4f}"} | {r.get("strict_pass", "")} | {note} |')
    lines += ["", f'Answer SHA-256: `{report["answer_sha256"]}`', f'Workflow: {report["workflow_url"]}']
    (out / "grade.md").write_text("\n".join(lines) + "\n")
    print("\n".join(lines))


if __name__ == "__main__":
    main()
