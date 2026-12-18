#!/usr/bin/env python3
"""Total-score calculator.
usage: score_calc.py scores.json
scores.json: {"1": [partial, strict], ..., "14": [partial, strict]}; use null partial for an ungraded question
(infrastructure error) — it is listed separately and excluded from the mean unless you put a number there."""
import json, sys
d = {int(k): v for k, v in json.load(open(sys.argv[1])).items()}
graded = {q: v for q, v in d.items() if v[0] is not None}
missing = [q for q in range(1, 15) if q not in d]
ungraded = [q for q, v in d.items() if v[0] is None]
for q in range(1, 15):
    v = d.get(q); print(f"Q{q:>2}: " + ("missing (count as 0 by default)" if v is None else ("ungraded" if v[0] is None else f"partial {v[0]:.4f}  strict {v[1]}")))
tot = sum(v[0] for v in graded.values())
n = 14 - len(ungraded)
print(f"\ntotal (missing=0, ungraded excluded): {tot:.4f}/{n} = {tot/n*100:.2f}/100")
print(f"strict passes: {sum(int(v[1] or 0) for v in d.values())}/14")
if ungraded: print("ungraded:", ungraded)
