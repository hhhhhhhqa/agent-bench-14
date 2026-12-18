#!/usr/bin/env bash
set -euo pipefail
cd grading/lean_workspace
lake exe cache get
lean=$(realpath "$(lake env which lean)")
export LEAN_PATH="$(lake env printenv LEAN_PATH)"
cd ../..
mkdir -p parts
docker run --rm --network none --read-only --cap-drop ALL --security-opt no-new-privileges \
 --memory 8g --pids-limit 512 --cpus 2 --user "$(id -u):$(id -g)" --tmpfs /tmp:rw,size=512m \
 -v "$PWD:$PWD:ro" -v "$HOME/.elan/toolchains:$HOME/.elan/toolchains:ro" \
 -e LEAN_PATH -e LEAN_BIN="$lean" -w "$PWD" python:3.12-bookworm \
 sh -ec 'python3 grading/lean_grader/grade_lean.py submission.md --templates exam/lean --workspace grading/lean_workspace --out /tmp/results >&2
 cat /tmp/results/lean_grade.json' >parts/lean_grade.json 2>lean.log || { tail -c 2000 lean.log; exit 1; }
