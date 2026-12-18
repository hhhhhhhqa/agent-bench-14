#!/usr/bin/env bash
set -euo pipefail
cd grading/deepswe
mkdir -p tmp "submissions/run/$TASK" results/run
cp ../../submission.md "submissions/run/$TASK/answer.md"
mapfile -t prefixes < <(jq -r '.allowed_prefixes[]' "grader/tasks/$TASK/task.json")
if ! python3 grader/extract_submission.py ../../submission.md tmp/model.patch "${prefixes[@]}" 2>tmp/patch-extraction-error.txt; then
  echo 'invalid submission patch' > tmp/model.patch
fi
bash grader/build_verifier.sh "$TASK" local/verifier:task tmp/env.json
# Keep untrusted output in the container. Only copy out fixed report files.
id=$(docker create --network none --cpus 2 --memory 8g --pids-limit 1024 --security-opt no-new-privileges \
  -v "$PWD/tmp/model.patch:/logs/artifacts/model.patch:ro" local/verifier:task timeout 1800 /tests/test.sh)
trap 'docker rm -f "$id" >/dev/null' EXIT
docker start "$id"
docker wait "$id" >results/run/container-status.txt
for f in reward.json ctrf.json; do
  docker cp "$id:/logs/verifier/$f" "results/run/$f" || continue
  test ! -L "results/run/$f" && test -f "results/run/$f" || exit 1
done
cp tmp/env.json results/run/environment.json
python3 grader/make_report.py run "$TASK" >/dev/null
mkdir -p ../../parts
cp results/run/grade.json "../../parts/$QUESTION-grade.json"
cp tmp/env.json "../../parts/$QUESTION-environment.json"
