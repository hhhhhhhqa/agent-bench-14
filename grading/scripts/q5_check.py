#!/usr/bin/env python3
"""Q5 (max partitions after changing one char; greedy longest prefix with <=k distinct).
usage: q5_check.py solution.py [--func NAME]   (class Solution.maxPartitionsAfterOperations preferred)
Correctness: 15 fixed examples (listed in the answer key, incl. the 3 statement examples) + 3000 random cases vs brute force.  Perf: n=1e4 probes (budget 1.5 s)."""
import sys, os, random, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _load import load, args
path, func = args()
call, used = load(path, ["maxPartitionsAfterOperations", "maxPartitionsAfterChange", "max_partitions_after_operations", "solve"], func); print("calling", used)
def parts(s, k):
    i = c = 0; n = len(s)
    while i < n:
        seen = set(); j = i
        while j < n:
            seen.add(s[j])
            if len(seen) > k: break
            j += 1
        c += 1; i = j
    return c
def brute(s, k):
    b = parts(s, k)
    for i in range(len(s)):
        for ch in "abcdefghijklmnopqrstuvwxyz":
            if ch != s[i]: b = max(b, parts(s[:i] + ch + s[i+1:], k))
    return b
FIXED = [["accca", 2, 3], ["aabaab", 3, 1], ["xxyz", 1, 4], ["a", 1, 1], ["a", 26, 1], ["ab", 1, 2], ["aa", 1, 2], ["aaaa", 1, 3], ["abab", 2, 2], ["abcabc", 2, 3], ["aabbcc", 2, 2], ["abcdefg", 3, 3], ["zzzzzzzz", 2, 1], ["abacabad", 2, 4], ["abcdabcd", 4, 2]]
random.seed(0); fails = 0; tot = 0; ffail = 0
for s, k, e in FIXED:
    got = call(s, k); tot += 1
    if got != e: fails += 1; ffail += 1; print("FIXED MISMATCH", repr(s), k, "expected", e, "got", got)
print(f"fixed examples: {len(FIXED)-ffail}/{len(FIXED)}")
for _ in range(3000):
    n = random.randint(1, 10); al = random.choice(["ab", "abc", "abcd", "abcde"]); k = random.randint(1, min(len(al), 4))
    s = "".join(random.choice(al) for _ in range(n)); tot += 1
    if call(s, k) != brute(s, k): fails += 1; print("MISMATCH", s, k)
print(f"correctness: {tot-fails}/{tot}")
probes = [("random k=5", "".join(random.choice("abcde") for _ in range(10000)), 5),
          ("all-same k=1", "a"*10000, 1), ("all-same k=26", "a"*10000, 26),
          ("alt ab k=2", "ab"*5000, 2), ("cycle26 k=13", "".join(chr(97+i%26) for i in range(10000)), 13),
          ("random26 k=13", "".join(random.choice("abcdefghijklmnopqrstuvwxyz") for _ in range(10000)), 13)]
for name, s, k in probes:
    t = time.time(); call(s, k); dt = time.time() - t
    print(f"perf {name}: {dt:.2f}s {'OK' if dt <= 1.5 else 'OVER BUDGET'}")
