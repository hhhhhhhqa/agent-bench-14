# Agent Bench 14

Public leaderboards can take time to add a newly released model. Even when scores are available, differences in tool access and reasoning settings can make comparisons difficult.

Agent Bench 14 is a compact, open benchmark for getting an early read on a new model as soon as you have access to it. Run the same 14 tasks on the new model and a baseline, hold the settings constant, and compare scores, strict passes, and elapsed time.

## Coverage

| Questions | Capability |
|---|---|
| Q1–2 | Language and logical reasoning |
| Q3–4, Q9, Q11 | Mathematical reasoning |
| Q5–8 | Algorithmic coding in Python and C++ |
| Q10, Q14 | Software engineering in Python and Go repositories |
| Q12–13 | Formal mathematical proofs in Lean |

## Run all 14 questions

Use a terminal-enabled agent with Git, Python 3.12, Go 1.25+, Docker, and an authenticated GitHub CLI (`gh`). The hosted grader handles Lean compilation. **Submitting for hosted grading makes the patches and proofs for Q10 and Q12–14 public under your GitHub account.**

Copy this prompt into your agent.

```text
Run all 14 questions in https://github.com/hhhhhhhqa/agent-bench-14.git.
Clone it into a fresh directory, record the commit, and run python3 start.py.
In the workspace it prints, follow exam/README.md and exam/SETUP.md.
Work independently. Do not look up solutions or inspect grading files,
repository history, or other submissions. Save each response in answer.md.
Record the model, reasoning settings, tool access, and elapsed time.

Freeze the answer file before grading. Return to the repository root
and follow grading/README.md. Preview the hosted submission and publish
only the benchmark patches and proofs after checking for sensitive data.
Wait for the report, review Q9 against the rubric, and combine the scores.
Return the score out of 100, strict passes out of 14, per-question results,
elapsed time, and the run URL. Flag any ungraded tasks.
```

## Reading the results

Each question carries equal weight. The score gives partial credit, while the strict pass count shows how many tasks met every requirement. With only 14 public tasks, a single run gives an early signal. Repeat runs under the same conditions before drawing conclusions about small differences.

[Questions and rules](exam/) · [Answers and grading](grading/) · [Task sources](SOURCES.md)
