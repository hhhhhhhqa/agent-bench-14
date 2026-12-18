#!/usr/bin/env python3
"""Extract and validate a model patch from the submitted answer Markdown."""

from __future__ import annotations

import re
import sys
from pathlib import Path, PurePosixPath


MAX_PATCH_BYTES = 2_000_000


def extract_candidates(text: str) -> list[str]:
    marked = re.findall(
        r"<!-- MODEL_PATCH_BEGIN -->\s*```(?:diff|patch)?\s*\n(.*?)\n```\s*<!-- MODEL_PATCH_END -->",
        text,
        re.S | re.I,
    )
    if marked:
        return [candidate.rstrip() + "\n" for candidate in marked]

    blocks = re.findall(r"```(?:diff|patch)\s*\n(.*?)\n```", text, re.S | re.I)
    diffs = [block.rstrip() for block in blocks if "diff --git " in block]
    if not diffs:
        raise ValueError("answer.md contains no git-style unified diff")
    return [candidate + "\n" for candidate in diffs]


def validate(patch: str, allowed_prefixes: tuple[str, ...]) -> None:
    encoded = patch.encode()
    if len(encoded) > MAX_PATCH_BYTES:
        raise ValueError(f"patch is larger than {MAX_PATCH_BYTES} bytes")
    matches = re.findall(r'^diff --git a/(.+?) b/(.+?)$', patch, re.M)
    if not matches:
        raise ValueError("patch has no 'diff --git' file headers")
    for old, new in matches:
        for raw in (old, new):
            path = PurePosixPath(raw)
            if path.is_absolute() or ".." in path.parts:
                raise ValueError(f"unsafe patch path: {raw}")
            in_scope = any(
                path == PurePosixPath(prefix) or PurePosixPath(prefix) in path.parents
                for prefix in allowed_prefixes
            )
            if not in_scope:
                allowed = ", ".join(f"{prefix}/**" for prefix in allowed_prefixes)
                raise ValueError(f"out-of-scope patch path (allowed: {allowed}): {raw}")


def extract_for_scope(text: str, allowed_prefixes: tuple[str, ...]) -> str:
    matches: list[str] = []
    failures: list[str] = []
    for index, candidate in enumerate(extract_candidates(text), start=1):
        try:
            validate(candidate, allowed_prefixes)
        except ValueError as exc:
            failures.append(f"patch {index}: {exc}")
        else:
            matches.append(candidate)

    if len(matches) == 1:
        return matches[0]
    if len(matches) > 1:
        raise ValueError("answer.md contains multiple patches matching this task's path scope")

    detail = "; ".join(failures)
    raise ValueError(f"answer.md contains no patch matching this task's path scope ({detail})")


def main() -> None:
    if len(sys.argv) < 4:
        raise SystemExit(
            "usage: extract_submission.py INPUT_ANSWER_MD OUTPUT_PATCH ALLOWED_PREFIX [...]"
        )
    source = Path(sys.argv[1])
    destination = Path(sys.argv[2])
    if not source.is_file():
        raise SystemExit(f"submission not found: {source}")
    allowed_prefixes = tuple(sys.argv[3:])
    if any(not prefix or prefix.startswith("/") or ".." in PurePosixPath(prefix).parts for prefix in allowed_prefixes):
        raise SystemExit("invalid allowed path prefix")
    try:
        patch = extract_for_scope(source.read_text(errors="replace"), allowed_prefixes)
    except ValueError as exc:
        raise SystemExit(str(exc)) from exc
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_text(patch)
    print(f"extracted {len(patch.encode())} bytes touching {patch.count('diff --git ')} file(s)")


if __name__ == "__main__":
    main()
