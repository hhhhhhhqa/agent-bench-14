# Environment setup

Use Git, Python 3.12, Go 1.25+, Docker, and GitHub CLI. Run `gh auth status` and sign in with `gh auth login` if needed. Pull the coding grader with `docker pull python:3.12-bookworm`.

Start in the exported workspace's `exam/` directory. Keep this shell open so that `$BENCH` remains available. Return to the exported workspace after setup.

```bash
export EXAM="$PWD"
export BENCH="$(mktemp -d)"
cd "$BENCH"
```

## Q10 · Python 3.12

```bash
git clone https://github.com/nidhaloff/igel.git igel
git -C igel checkout -B benchmark-base bf4544d6c86ab4ace21254cb38a011ce3e845700
python3.12 -m venv igel-venv
igel-venv/bin/pip install -r "$EXAM/deps/igel-requirements.txt"
(cd igel/tests/test_igel && PYTHONPATH="$BENCH/igel" "$BENCH/igel-venv/bin/python" -m pytest -q)
```

## Q14 · Go 1.25+

```bash
git clone https://github.com/liweiyi88/onedump.git onedump
git -C onedump checkout -B benchmark-base a48e806195c538a73b6916b281939577b370952d
(cd onedump && go mod download && go build ./...)
```

## Q12–13 · Optional local Lean checks

The hosted grader compiles the proofs. To check them locally as well, use elan to install Lean and Mathlib 4.31.0. Allow several GB of disk space.

```bash
mkdir lean-workspace
cd lean-workspace
echo 'leanprover/lean4:v4.31.0' > lean-toolchain
printf 'name = "benchmark"\nversion = "0.1.0"\n\n[[require]]\nname = "mathlib"\nscope = "leanprover-community"\nrev = "v4.31.0"\n' > lakefile.toml
lake update && lake exe cache get
# Check a temporary file with lake env lean /absolute/path/to/proof.lean
```
