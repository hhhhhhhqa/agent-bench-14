# 一次可复核的判分演示

这是一份专门测试判分器的混合答卷。三段答案分别检查完整通过、部分通过和功能缺失。它们不代表任何模型的成绩。

| 提交内容 | 云端结果 | 如何理解 |
|---|---|---|
| Q10 · [参考补丁](../q10.diff) | 功能 24/24，回归 2/2 | 全部通过，严格通过计 1 |
| Q12 · 只交 s01 | 1/16 步，3/100 分 | 单步证明成立，整题仍未完成 |
| Q14 · 只声明 encryption 包 | 功能 0/82，回归 6/6 | 主分 6.82%，加权功能分 0%，严格通过计 0 |

[示例答卷](sample.md) · [云端原始报告](result.json) · [GitHub Actions 运行记录](https://github.com/hhhhhhhqa/agent-bench-14/actions/runs/50335863509)

在仓库根目录运行下面的命令。不用登录，不用安装 Docker。它会验证答卷内容是否对应回执，再计算所选三题的均分。原报告把未提交的 Q13 列为零分，新版报告会标为 not_submitted。

```bash
python3 grade.py grading/examples/sample.md --remote grading/examples/result.json --only 10 12 14
```

另有[单步 Lean 样例](lean.md)，可对照 [Q13.s08 模板](../../exam/lean/q13/s08.lean) 查看答卷格式。评分时会自动把提交的代码填入模板，再交给 Lean 检查。

[单独运行 Lean 的回执](lean-result.json)显示，Q13.s08 得到 3/3 分，其余 15 步未作答，因此整题为 3/100。[该次运行](https://github.com/hhhhhhhqa/agent-bench-14/actions/runs/50336563089)用时 2 分 37 秒，跳过了两个工程任务。可在本地复核。

```bash
python3 grade.py grading/examples/lean.md --only 13 --remote grading/examples/lean-result.json
```
