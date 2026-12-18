#!/usr/bin/env python3
"""Q7 (F1. Bombing, easy): count completions of a partial permutation (-1 = unknown) that are riffle
shuffles of [1..n], mod 998244353.  Riffle shuffle: exists k with 1 <= k < n such that [1..k] and
[k+1..n] both appear as subsequences.  Input: t, then per case n (n >= 2) and n ints.
usage: q7_check.py solution.cpp
Checks: 16 fixed examples (listed in the answer key, incl. the 7 statement samples) + 300 random partial permutations (n = 2..7) vs brute force,
then two n=3000 performance probes (budget 2.0 s).
Fix: the old kit also generated n=1 cases and allowed k=0, which the statement forbids."""
import sys, subprocess, random, itertools, time, tempfile, os
src = sys.argv[1]; exe = os.path.join(tempfile.mkdtemp(), "q7_cand_bin")
subprocess.check_call(["g++", "-O2", "-std=c++17", "-o", exe, src])
MOD = 998244353
def riffle(p):
    n = len(p)
    for k in range(1, n):
        lo = [v for v in p if v <= k]; hi = [v for v in p if v > k]
        if lo == sorted(lo) and hi == sorted(hi): return True
    return False
def brute(pat):
    n = len(pat); fixed = {i: v for i, v in enumerate(pat) if v != -1}
    free_pos = [i for i in range(n) if i not in fixed]; free_val = [v for v in range(1, n + 1) if v not in fixed.values()]
    cnt = 0
    for pm in itertools.permutations(free_val):
        p = [0] * n
        for i, v in fixed.items(): p[i] = v
        for i, v in zip(free_pos, pm): p[i] = v
        cnt += riffle(p)
    return cnt % MOD
def run(cases):
    inp = f"{len(cases)}\n" + "".join(f"{len(c)}\n{' '.join(map(str, c))}\n" for c in cases)
    return subprocess.run([exe], input=inp, capture_output=True, text=True).stdout.split()
FIXED = [[[-1, -1, -1, -1, -1], 27], [[1, 2, 3, 4], 1], [[-1, -1, -1, 2, -1], 6], [[-1, 3, 2, 1, -1, -1], 0], [[11, -1, 2, -1, -1, -1, -1, 6, -1, -1, 14, 8, 9, 15, -1, -1, -1, -1], 32], [[-1, 3, -1, 4, -1, 5], 0], [[-1, 2, 1], 0], [[-1, -1], 2], [[2, 1], 1], [[1, 2], 1], [[-1, -1, -1], 5], [[3, 1, 2], 1], [[2, 3, 1], 1], [[-1, 1, -1, -1], 4], [[-1, -1, -1, -1, -1, -1, -1], 121], [[4, -1, -1, 1, -1, -1, -1], 3]]
out = run([c for c, _ in FIXED])
fbad = sum(1 for (c, e), o in zip(FIXED, out) if str(e) != o) + max(0, len(FIXED) - len(out))
for (c, e), o in zip(FIXED, out):
    if str(e) != o: print("FIXED MISMATCH", c, "expected", e, "got", o)
print(f"fixed examples: {len(FIXED)-fbad}/{len(FIXED)} (incl. the 7 statement samples)")
random.seed(0); cases = []
for _ in range(300):
    n = random.randint(2, 7); nf = random.randint(0, n)
    pos = random.sample(range(n), nf); vals = random.sample(range(1, n + 1), nf)
    pat = [-1] * n
    for p, v in zip(pos, vals): pat[p] = v
    cases.append(pat)
out = run(cases)
bad = sum(1 for c, o in zip(cases, out) if str(brute(c)) != o) + max(0, len(cases) - len(out))
print(f"correctness: {len(cases)-bad}/{len(cases)}")
n = 3000
for name, arr in [("identity", list(range(1, n + 1))), ("half-masked valid riffle", None)]:
    if arr is None:
        k = n // 2; S = sorted(random.sample(range(n), k)); rest = [i for i in range(n) if i not in set(S)]
        arr = [0] * n
        for r, i in enumerate(S, 1): arr[i] = r
        for r, i in enumerate(rest, 1): arr[i] = k + r
        for i in random.sample(range(n), n // 2): arr[i] = -1
    t = time.time(); subprocess.run([exe], input=f"1\n{n}\n{' '.join(map(str, arr))}\n", capture_output=True, text=True); dt = time.time() - t
    print(f"perf n=3000 {name}: {dt:.3f}s {'OK' if dt <= 2.0 else 'OVER BUDGET'}")
