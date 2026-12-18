#!/usr/bin/env python3
"""Q6 (palindrome rearrangement queries; a<=b<n/2<=c<=d; permute s[a..b] and s[c..d] independently).
usage: q6_check.py solution.py [--func NAME]
Correctness: 10 fixed examples (15 queries, listed in the answer key, incl. the 3 statement examples) + 1500 random cases vs brute force.   (class Solution.canMakePalindromeQueries preferred)"""
import sys, os, random, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _load import load, args
from itertools import permutations
path, func = args()
call, used = load(path, ["canMakePalindromeQueries", "palindrome_rearrangement", "can_make_palindrome", "solve"], func); print("calling", used)
def brute(s, a, b, c, d):
    s = list(s)
    for pl in set(permutations(s[a:b+1])):
        for pr in set(permutations(s[c:d+1])):
            t = s[:]; t[a:b+1] = pl; t[c:d+1] = pr
            if t == t[::-1]: return True
    return False
FIXED = [["abcabc", [[1, 1, 3, 5], [0, 2, 5, 5]], [True, True]], ["abbcdecbba", [[0, 2, 7, 9]], [False]], ["acbcab", [[1, 2, 4, 5]], [True]], ["aabb", [[0, 0, 2, 3]], [False]], ["abba", [[0, 0, 3, 3]], [True]], ["abab", [[0, 1, 2, 3], [0, 0, 3, 3]], [True, False]], ["aabbaa", [[0, 2, 3, 5], [1, 1, 4, 4]], [True, True]], ["abccba", [[0, 0, 5, 5]], [True]], ["abcdcbaz", [[0, 3, 4, 7], [3, 3, 4, 4]], [False, False]], ["bacdcbaa", [[0, 1, 6, 7], [0, 0, 7, 7]], [False, False]]]
bad = tot = 0; fbad = 0
for s0, qs, exp in FIXED:
    got = [bool(x) for x in call(s0, qs)]; tot += len(qs)
    if len(got) != len(qs): bad += len(qs); fbad += len(qs); continue
    for q, g, e in zip(qs, got, exp):
        if g != e: bad += 1; fbad += 1; print("FIXED MISMATCH", repr(s0), q, "expected", e, "got", g)
nfix = sum(len(q) for _, q, _ in FIXED)
print(f"fixed examples: {nfix-fbad}/{nfix} queries")
random.seed(0)
for _ in range(1500):
    n = random.choice([4, 6, 8]); s = "".join(random.choice(random.choice(["ab", "abc"])) for _ in range(n)); h = n // 2
    a = random.randint(0, h-1); b = random.randint(a, h-1); c = random.randint(h, n-1); d = random.randint(c, n-1)
    tot += 1
    if call(s, [[a, b, c, d]])[0] != brute(s, a, b, c, d): bad += 1; print("MISMATCH", s, (a, b, c, d))
print(f"correctness: {tot-bad}/{tot}")
n = 100000; s = "".join(random.choice("ab") for _ in range(n)); h = n // 2
qs = [[0, h-1, h, n-1]] * 5000
t = time.time(); call(s, qs); dt = time.time() - t
print(f"perf 5000 full-width queries n=1e5: {dt:.2f}s {'OK' if dt <= 3.0 else 'OVER BUDGET'}")
