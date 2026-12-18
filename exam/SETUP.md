# 仅准备选中题目需要的环境

短测只需 Python 3.10+ 和 Git。Q5–8 的统一评分环境用 Docker，提前执行 `docker pull python:3.12-bookworm`。云端提交需要 GitHub CLI，先用自己的账号执行 `gh auth login`，再用 `gh auth status` 检查。仅提交 Lean 时可以跳过以下全部步骤。

从考试目录执行，保持同一终端。每次用全新的临时目录，不复用以前的解答。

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

## Q12、Q13 · 可选的本地自检

如已安装 elan，可预装 Lean 和 Mathlib 4.31.0。首次下载需要数 GB 空间。若只用云端判分，直接在题目模板上写证明即可。

```bash
mkdir lean-workspace
cd lean-workspace
echo 'leanprover/lean4:v4.31.0' > lean-toolchain
printf 'name = "benchmark"\nversion = "0.1.0"\n\n[[require]]\nname = "mathlib"\nscope = "leanprover-community"\nrev = "v4.31.0"\n' > lakefile.toml
lake update && lake exe cache get
# 用 lake env lean /absolute/path/to/proof.lean 检查临时证明文件
```
