# 判分指南

在仓库根目录操作。先锁定答卷，再启动评分。答卷与评分可以交给两个不同的 Agent。用同一个 Agent 时，请保留脚本打印的答卷 SHA-256，复核期间不要覆盖原文件。

## 三题短测

```bash
A=/path/to/answer.md
python3 grade.py "$A" --only 1 2 3
```

`miss` 后面是答错的位置。假设三道题分别答对 18/20、2/3、24/24，得分就是 (0.9 + 2/3 + 1) ÷ 3 × 100 = **85.56**，严格通过 **1/3**。每题权重相同，空位多的题不会自动获得更高权重。

## 云端判分

只跑 Lean 时，在以下两个命令后都加 `--only 12 13`。脚本默认只预览含代码块的 Q10、Q12、Q13、Q14 作答段落。仔细检查补丁中是否混入本地路径、密钥或非公开信息。

```bash
python3 submit.py "$A"
python3 submit.py "$A" --publish
```

第二条命令用你自己的 GitHub CLI 身份在 [Agent Bench 14](https://github.com/hhhhhhhqa/agent-bench-14/issues) 创建公开 Issue。正文用 gzip 和 Base64 编码，任何人都能还原。只需能创建 Issue，无需仓库写权限。作者仓库的 [Actions](../.github/workflows/grade.yml) 按首次发布的内容运行。评分任务使用只读仓库权限，候选代码在禁用网络的 Docker 容器中执行。脚本等待运行结束，下载 `report-编号/grade.md` 和 `grade.json`，并检查提交内容的摘要。

中断后用 `python3 submit.py --issue 123` 恢复下载，把 123 换为自己的 Issue 编号。运行产物保留 7 天，公开 Issue 仍会保留。超出大小限制时分题提交，合分时可在 `--remote` 后并列传入多个报告。不要把不同模型或不同尝试的报告混在一起。未登录时可以先在本地保存答卷。

## 全卷合分

Q9 需对照[推导](q9.md)复核，再把结果填到 `--q9`。下面假设 Q9 为 1 分，云端回执为 123。Docker 首次运行会拉取含 Python 和 GNU C++ 的镜像。只对自己信任的答卷运行本地评分。

```bash
python3 grade.py "$A" --docker --q9 1 --remote report-123/grade.json --json scores.json
```

主分为各题完成比例的算术平均值乘 100，严格通过数另外统计。未尝试为 0。缺少报告、运行异常或需要人工复核时显示 pending，暂停合分。先区分环境问题与代码错误。环境问题可对同一份答卷重跑；确认提交代码无法编译或执行时，该题记 0，可在另存的 scores.json 中将对应项改为 `[0,0]`，注明原因，所有题均有有效分数后用 `python3 grading/scripts/score_calc.py scores.json` 复算全卷。保留第一次提交，避免按题挑最高分。

## 答案与验收标准

| 题 | 主分及严格通过条件 | 可核查的依据 |
|---|---|---|
| Q1、2、3、4、11 | 分别按 20、3、24、30、29 个位置计正确率，全部匹配才通过 | [答案表](scripts/answer_keys.json) · [文字解答](answers.md) |
| Q5 | 15 个固定与 3,000 个随机样本，另有 6 个性能用例，每个 ≤1.5 秒 | [实现](scripts/q5_reference.py) · [检查](scripts/q5_check.py) |
| Q6 | 15 个固定与 1,500 个随机查询，另测 5,000 个大查询，合计 ≤3 秒 | [实现](scripts/q6_reference.py) · [检查](scripts/q6_check.py) |
| Q7 | 16 个固定与 300 个随机样本，另有两个大输入，每个 ≤2 秒 | [实现](scripts/q7_reference.cpp) · [检查](scripts/q7_check.py) |
| Q8 | 20 个固定与 8,215 个对拍样本，另查官方样例及 10,000 组输入 ≤3 秒 | [实现](scripts/q8_reference.cpp) · [检查](scripts/q8_check.py) |
| Q9 | 结果等价且正确排除内环得 1，仅算术错误得 0.5，其余 0 | [解法](q9.md) |
| Q10 | 24 个功能测试加 2 个回归测试，通过数除以 26。越界改动记零 | [参考补丁](q10.diff) · [测试](deepswe/grader/tasks/igel-persist-feature-schema/test.patch) |
| Q12、13 | 每题 16 步，按分值累计后除以 100。全部通过后还要合并证明并通过公理审计 | [判分器](lean_grader/grade_lean.py) · [权重与定理](lean_grader/steps_meta.json) |
| Q14 | 82 个功能测试加 6 个回归测试，通过数除以 88。补丁必须符合目录限制 | [测试](deepswe/grader/tasks/onedump-dump-encryption-pipeline/test.patch) · [分组](deepswe/grader/tasks/onedump-dump-encryption-pipeline/task.json) |

Q5–8 的主分按正确样本占比计算。严格通过还要求性能达标，硬件差异会影响结果。Q8 的对拍是将候选程序与参考实现逐例比较，未覆盖比赛平台的全部测试。Q10、Q14 需要全部用例通过才算严格通过。Q14 另报加权功能分，流式加密占 45%、管线集成 30%、密钥处理 20%、配置校验 5%，只用于定位问题。

Q12、Q13 每步单独编译，允许调用同题前序结论。合并检查时不再把这些前序结论当作公理。原题包对两道 Lean 题和 Q14 提供可执行验收标准，没有完整标准证明或唯一的 Go 参考补丁。公开版保留这一做法。
