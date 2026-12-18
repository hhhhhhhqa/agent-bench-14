#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 3 ]]; then
  echo "Usage: $0 TASK IMAGE ENVIRONMENT_JSON" >&2
  exit 2
fi
task="$1"
image="$2"
environment_path="$3"
case "$task" in
  igel-persist-feature-schema) base_commit=bf4544d6c86ab4ace21254cb38a011ce3e845700 ;;
  onedump-dump-encryption-pipeline) base_commit=a48e806195c538a73b6916b281939577b370952d ;;
  *) echo "Unsupported verifier task" >&2; exit 2 ;;
esac
context="grader/tasks/$task"
mkdir -p "$(dirname "$environment_path")"
build_log="$(mktemp)"
trap 'rm -f "$build_log"' EXIT
mode=original
reason=""
status=failed
image_id=""
write_environment() {
  TASK="$task" BASE_COMMIT="$base_commit" MODE="$mode" REASON="$reason" \
  BUILD_STATUS="$status" IMAGE_ID="$image_id" CONTEXT="$context" \
  python3 - "$environment_path" <<'PY'
import hashlib, json, os, pathlib, sys
context = pathlib.Path(os.environ["CONTEXT"])
dockerfile = context / ("Dockerfile.rebuild" if os.environ["MODE"] == "rebuilt" else "Dockerfile")
lock = context / "requirements-rebuild.lock"
def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest() if path.is_file() else None
data = {
    "schema_version": "1",
    "task": os.environ["TASK"],
    "repository_base_commit": os.environ["BASE_COMMIT"],
    "environment_mode": os.environ["MODE"],
    "build_status": os.environ["BUILD_STATUS"],
    "fallback_reason": os.environ["REASON"] or None,
    "dockerfile_sha256": digest(dockerfile),
    "python_lock_sha256": digest(lock) if os.environ["MODE"] == "rebuilt" else None,
    "verifier_image_id": os.environ["IMAGE_ID"] or None,
    "grader_commit": os.environ.get("GITHUB_SHA"),
    "equivalent_to_original_image": os.environ["MODE"] == "original",
}
pathlib.Path(sys.argv[1]).write_text(json.dumps(data, indent=2) + "\n")
PY
}
trap 'write_environment; rm -f "$build_log"' EXIT

if docker build -t "$image" "$context" 2>&1 | tee "$build_log"; then
  status=success
elif [[ -f "$context/Dockerfile.rebuild" ]] &&
     grep -Eqi '429.*Too Many Requests|toomanyrequests: Data limit exceeded' "$build_log" &&
     grep -q 'public.ecr.aws' "$build_log"; then
  mode=rebuilt
  reason=ecr_rate_limit
  echo "::warning::ECR quota blocked the original image; using the documented rebuilt environment."
  if docker build -f "$context/Dockerfile.rebuild" -t "$image" "$context"; then
    status=success
  else
    reason=rebuilt_environment_build_failed
  fi
else
  reason=original_environment_build_failed
fi

if [[ "$status" == success ]]; then
  image_id="$(docker image inspect --format '{{.Id}}' "$image")"
  echo "Verifier environment: $mode"
  exit 0
fi
echo "::error::Verifier environment build failed ($reason); no model score is available."
exit 1
