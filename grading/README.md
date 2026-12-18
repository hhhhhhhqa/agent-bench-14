# Grading the full benchmark

Freeze the answer file before opening any reference material. Run the following commands from the repository root. Retain the answer SHA-256, repository commit, model settings, and elapsed time with the report.

## Hosted checks

```bash
A=/absolute/path/to/answer.md
python3 submit.py "$A"
```

Inspect the preview for personal information, secrets, and unrelated changes. The next command posts the Q10, Q12, Q13, and Q14 sections containing code to a **public GitHub Issue** under your account. Anyone can decode the compressed submission.

```bash
python3 submit.py "$A" --publish
```

The [workflow](../.github/workflows/grade.yml) runs the submitted patches and Lean proofs in containers with networking disabled. The script waits for the result, downloads `grade.md` and `grade.json` into `report-<issue number>/`, and verifies the submission hash. You need permission to open an issue, with no repository write access required.

If interrupted, run `python3 submit.py --issue 123`, replacing 123 with your issue number. Artifacts expire after seven days. The public issue remains accessible. If a submission exceeds the size limit, split the hosted sections using `--only` and pass the corresponding report paths together after `--remote`.

## Combine all 14 scores

Review Q9 against the [solution](q9.md). Award 1 for an equivalent exact result with a correct boundary argument, 0.5 for a correct method with only an arithmetic error, and 0 otherwise. Record who reviewed it. Replace the example Q9 score and issue number below with the actual values.

```bash
python3 grade.py "$A" --docker --q9 1 --remote report-123/grade.json --json scores.json
```

The score out of 100 is the mean of all 14 fractional scores multiplied by 100. Report the number of strict passes separately. Unattempted tasks earn zero. A pending result blocks the total. Resolve infrastructure failures by rerunning the same frozen submission. If the submitted code itself cannot compile or run, record the reason, set that question to `[0,0]` in a copy of the scores file, and recalculate with `python3 grading/scripts/score_calc.py <corrected-file.json>` once all questions have valid scores.

## Rubric and references

| Questions | Scoring | References |
|---|---|---|
| Q1–4, Q11 | Fraction of correct positions out of 20, 3, 24, 30, and 29 respectively. All must match for a strict pass. | [Answers](answers.md) · [Keys](scripts/answer_keys.json) |
| Q5 | 15 fixed and 3,000 random cases. Six performance probes, 1.5 seconds each. | [Solution](scripts/q5_reference.py) · [Checker](scripts/q5_check.py) |
| Q6 | 15 fixed and 1,500 random queries. Three seconds for 5,000 large queries. | [Solution](scripts/q6_reference.py) · [Checker](scripts/q6_check.py) |
| Q7 | 16 fixed and 300 random cases. Two large inputs, two seconds each. | [Solution](scripts/q7_reference.cpp) · [Checker](scripts/q7_check.py) |
| Q8 | 20 fixed cases and 8,215 comparisons with the reference. Official samples and a three-second limit for 10,000 inputs. | [Solution](scripts/q8_reference.cpp) · [Checker](scripts/q8_check.py) |
| Q9 | Full, half, or zero credit under the manual rubric above. | [Derivation](q9.md) |
| Q10 | Tests passed out of 26, including 24 feature and two regression tests. Out-of-scope changes earn zero. | [Patch](q10.diff) · [Tests](deepswe/grader/tasks/igel-persist-feature-schema/test.patch) |
| Q12–13 | Each question has 16 independently compiled steps worth 100 points in total. A strict pass also requires successful assembly and an axiom audit. | [Grader](lean_grader/grade_lean.py) · [Weights and statements](lean_grader/steps_meta.json) |
| Q14 | Tests passed out of 88, including 82 feature and six regression tests. Patches must respect the directory restrictions. | [Tests](deepswe/grader/tasks/onedump-dump-encryption-pipeline/test.patch) · [Groups](deepswe/grader/tasks/onedump-dump-encryption-pipeline/task.json) |

Q5–8 earn partial credit by correctness. Strict passes also require meeting the performance limits. Use comparable hardware across runs. The Q8 checker covers the supplied samples and reference comparisons only.

Q10 and Q14 require every test to pass for a strict pass. Q14 also reports a diagnostic feature score weighted by streaming encryption (45%), pipeline integration (30%), key handling (20%), and configuration validation (5%). This diagnostic does not affect the overall score.

Q12 and Q13 allow earlier results as assumptions during individual checks. The assembled proof must discharge those dependencies. For these questions and Q14, the original materials provide executable acceptance criteria without a complete reference proof or Go patch.
