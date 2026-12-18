# Exam rules

Use the workspace printed by `python3 start.py`. It contains an `exam/` directory and a writable copy of [answer.md](answer.md). Follow [setup](SETUP.md) before starting the clock. Record the model, reasoning settings, and tools in the answer file. Use `unknown` for unavailable metadata.

Start timing when you open Q01. Work through Q01.md to Q14.md in order. Read one task at a time, save its answer, and leave it unchanged. Q12 and Q13 share one session. Stop the clock when you save the final response. Exclude setup and grading time.

Use only the exam materials, the specified projects, and language, standard library, or Mathlib documentation. Do not search for solutions, inspect grading files, browse repository history, or read other submissions.

## Answer format

Keep all headings in the answer file. Replace the placeholders under `### Final answer`. Leave unanswered questions marked `Not attempted`.

| Questions | Required response |
|---|---|
| Q1 | One line of numbered terms, formatted as `1. term, 2. term, ...` |
| Q2 | Three comma-separated yes/no answers |
| Q3–4, Q11 | Comma-separated formula IDs only |
| Q5–8 | One fenced code block per answer, labeled python for Q5–6 and cpp for Q7–8 |
| Q9 | Exact perimeter and justification of the boundary |
| Q10, Q14 | Full Git diff in the markers specified in each task. Work offline after setup. Commit locally only. Allow 30 minutes per task and stop coding at minute 28. |
| Q12–13 | One fenced lean block under each attempted part in the proof record. Keep all 16 labels per question. |

## Lean session

Q12 and Q13 share **30 minutes** for reading, writing, and optional local compilation. Attempt the parts in any order. Submit only the tactic body after `:= by`. You may use earlier results supplied by the same question's template even if you skipped those parts.

Keep the theorem statement intact. Do not add axioms, declarations, or commands, or use `sorry`, `admit`, or `native_decide`. For local checks, replace the final placeholder in a temporary copy of the template. Record how many parts you checked or write `not checked`.

~~~~markdown
#### Question 12.s01
```lean
-- Insert the tactic body here.
```

#### Question 12.s02
Unanswered
~~~~

Freeze the proof record at the deadline. Start grading only after the entire answer file is final.
