#!/usr/bin/env python3
"""Convert a task verifier reward into stable JSON and Markdown artifacts."""

from __future__ import annotations

import hashlib
import json
import os
import sys
from pathlib import Path


def calculate_weighted_feature_score(
    result: Path, metadata: dict, reward: dict | None
) -> tuple[float | None, dict[str, dict] | None, str | None]:
    """Calculate an optional task-specific score without exposing test names."""
    groups = metadata.get("weighted_feature_groups")
    if not groups:
        return None, None, None

    weights = [float(group["weight"]) for group in groups]
    if abs(sum(weights) - 1.0) > 1e-9:
        return None, None, "weighted feature group weights do not sum to 1"

    if reward and reward.get("apply_failed"):
        breakdown = {
            group["name"]: {
                "label": group["label"],
                "passed": 0,
                "total": int(group["expected_total"]),
                "score": 0.0,
                "weight": float(group["weight"]),
                "weighted_contribution": 0.0,
            }
            for group in groups
        }
        return 0.0, breakdown, None

    ctrf_path = result / "ctrf.json"
    if not ctrf_path.is_file():
        return None, None, "verifier produced no ctrf.json for weighted feature scoring"
    try:
        ctrf = json.loads(ctrf_path.read_text())
        tests = ctrf["results"]["tests"]
    except Exception as exc:
        return None, None, f"invalid ctrf.json for weighted feature scoring: {exc}"

    counts = {group["name"]: {"passed": 0, "total": 0} for group in groups}
    unmatched: list[str] = []
    ambiguous: list[str] = []
    for test in tests:
        raw_name = str(test.get("name", ""))
        if not raw_name.startswith("[f2p] "):
            continue
        name = raw_name.removeprefix("[f2p] ")
        matched = [
            group
            for group in groups
            if any(name.startswith(prefix) for prefix in group["prefixes"])
        ]
        if len(matched) == 0:
            unmatched.append(name)
            continue
        if len(matched) > 1:
            ambiguous.append(name)
            continue
        bucket = counts[matched[0]["name"]]
        bucket["total"] += 1
        if test.get("status") == "passed":
            bucket["passed"] += 1

    if unmatched or ambiguous:
        return None, None, (
            "weighted feature classification failed "
            f"({len(unmatched)} unmatched, {len(ambiguous)} ambiguous tests)"
        )

    if sum(bucket["total"] for bucket in counts.values()) != metadata["f2p_total"]:
        return None, None, "weighted feature test total does not match task metadata"

    breakdown: dict[str, dict] = {}
    weighted_score = 0.0
    for group in groups:
        bucket = counts[group["name"]]
        expected = int(group["expected_total"])
        if bucket["total"] != expected:
            return None, None, (
                f"weighted feature group {group['name']} has {bucket['total']} tests, "
                f"expected {expected}"
            )
        score = bucket["passed"] / bucket["total"] if bucket["total"] else 0.0
        contribution = score * float(group["weight"])
        weighted_score += contribution
        breakdown[group["name"]] = {
            "label": group["label"],
            "passed": bucket["passed"],
            "total": bucket["total"],
            "score": score,
            "weight": float(group["weight"]),
            "weighted_contribution": contribution,
        }
    return weighted_score, breakdown, None


def main() -> None:
    if len(sys.argv) != 3:
        raise SystemExit("usage: make_report.py RUN_ID TASK")
    run_id = sys.argv[1]
    task = sys.argv[2]
    metadata_path = Path("grader/tasks") / task / "task.json"
    if not metadata_path.is_file():
        raise SystemExit(f"unsupported task: {task}")
    metadata = json.loads(metadata_path.read_text())
    if metadata.get("task") != task:
        raise SystemExit(f"invalid task metadata: {metadata_path}")

    result = Path("results") / run_id
    result.mkdir(parents=True, exist_ok=True)
    reward_path = result / "reward.json"
    workflow_url = os.environ.get("WORKFLOW_URL")
    submission_path = Path("submissions") / run_id / task / "answer.md"
    patch_path = Path("tmp") / "model.patch"
    patch_error_path = Path("tmp") / "patch-extraction-error.txt"

    def sha256(path: Path) -> str | None:
        if not path.is_file():
            return None
        return hashlib.sha256(path.read_bytes()).hexdigest()

    reward = None
    error = None
    if reward_path.exists():
        try:
            reward = json.loads(reward_path.read_text())
        except Exception as exc:
            error = f"invalid reward.json: {exc}"
    else:
        status_path = result / "container-status.txt"
        status = status_path.read_text().strip() if status_path.exists() else "unknown"
        error = f"verifier produced no reward.json (container status {status})"

    if patch_error_path.is_file():
        patch_error = patch_error_path.read_text(errors="replace").strip()
        if patch_error:
            message = f"submitted patch rejected: {patch_error}"
            error = f"{error}; {message}" if error else message

    weighted_feature_partial, feature_groups, weighted_error = (
        calculate_weighted_feature_score(result, metadata, reward)
    )
    if weighted_error:
        error = f"{error}; {weighted_error}" if error else weighted_error

    strict = int(reward.get("reward", 0)) if reward else 0
    report = {
        "schema_version": "1.1",
        "repository": os.environ.get("GITHUB_REPOSITORY", "local"),
        "run_id": run_id,
        "task": task,
        "submission_path": str(submission_path),
        "answer_sha256": sha256(submission_path),
        "patch_sha256": sha256(patch_path),
        "status": "passed" if strict == 1 else ("failed" if reward else "infrastructure_error"),
        "strict_pass": strict,
        "partial": reward.get("partial") if reward else None,
        "feature_partial": reward.get("f2p") if reward else None,
        "weighted_feature_partial": weighted_feature_partial,
        "feature_groups": feature_groups,
        "f2p_passed": reward.get("f2p_passed") if reward else None,
        "f2p_total": reward.get("f2p_total", metadata["f2p_total"]) if reward else metadata["f2p_total"],
        "p2p_passed": reward.get("p2p_passed") if reward else None,
        "p2p_total": reward.get("p2p_total", metadata["p2p_total"]) if reward else metadata["p2p_total"],
        "apply_failed": reward.get("apply_failed", 0) if reward else None,
        "workflow_run_url": workflow_url,
        "error": error,
    }
    (result / "grade.json").write_text(json.dumps(report, indent=2, ensure_ascii=False) + "\n")

    partial = "null" if report["partial"] is None else f'{report["partial"]:.4f}'
    feature_partial = (
        "null" if report["feature_partial"] is None else f'{report["feature_partial"]:.4f}'
    )
    weighted_partial = (
        "null"
        if report["weighted_feature_partial"] is None
        else f'{report["weighted_feature_partial"]:.4f}'
    )
    markdown = f"""# DeepSWE grading result

| Field | Result |
|---|---:|
| Task | `{task}` |
| Patch SHA-256 | `{report["patch_sha256"] or "unavailable"}` |
| Status | `{report["status"]}` |
| Strict pass | **{report["strict_pass"]}** |
| Official partial | **{partial}** |
| Feature partial | **{feature_partial}** |
| Weighted feature partial | **{weighted_partial}** |
| Feature tests | {report["f2p_passed"]}/{report["f2p_total"]} |
| Regression tests | {report["p2p_passed"]}/{report["p2p_total"]} |

Workflow: {workflow_url or "unavailable"}
"""
    if feature_groups:
        markdown += "\n## Weighted feature groups\n\n"
        markdown += "| Group | Passed | Score | Weight | Contribution |\n"
        markdown += "|---|---:|---:|---:|---:|\n"
        for group in feature_groups.values():
            markdown += (
                f'| {group["label"]} | {group["passed"]}/{group["total"]} | '
                f'{group["score"]:.4f} | {group["weight"]:.0%} | '
                f'{group["weighted_contribution"]:.4f} |\n'
            )
    if error:
        markdown += f"\nError: `{error}`\n"
    (result / "grade.md").write_text(markdown)
    print(json.dumps(report, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
