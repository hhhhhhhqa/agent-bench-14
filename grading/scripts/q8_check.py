#!/usr/bin/env python3
"""Q8 = Codeforces 2147G "Modular Tetration".  Input: t, then t lines "x y z" (m = x*y*z); output density mod 998244353.
usage: q8_check.py solution.cpp [--ref q8_reference.cpp]
Checks the 5 official samples, 20 fixed examples (listed in the answer key; the 5 samples plus 15 more whose
answers four independent implementations agree on) and a t=1e4 performance probe (budget 3.0 s).
With --ref, also runs a differential test against a reference implementation on ~8k cases
(all m <= 216, random, large primes, smooth numbers).  Hidden CF tests are not available offline,
so samples + differential agreement are strong evidence, not proof."""
import sys, subprocess, random, time, os, tempfile
here = os.path.dirname(os.path.abspath(__file__))
argv = sys.argv[1:]; ref = None
if "--ref" in argv:
    i = argv.index("--ref"); ref = argv[i + 1]; del argv[i:i + 2]
tmp = tempfile.mkdtemp()
def build(src, name):
    exe = os.path.join(tmp, name); subprocess.check_call(["g++", "-O2", "-std=c++17", "-o", exe, src]); return exe
exe = build(argv[0], "cand")
run = lambda e, inp: subprocess.run([e], input=inp, capture_output=True, text=True).stdout.split()
out = run(exe, open(f"{here}/q8_official_sample.in").read())
exp = open(f"{here}/q8_official_sample.out").read().split()
print("official samples:", sum(a == b for a, b in zip(out, exp)), "/", len(exp))
FIXED = [[[5, 1, 1], 499122177], [[5, 2, 1], 299473306], [[23, 1, 1], 893685162], [[10, 10, 2], 913393583], [[9, 3, 37], 705965601], [[2, 1, 1], 499122177], [[3, 1, 1], 499122177], [[4, 1, 1], 748683265], [[6, 1, 1], 166374059], [[7, 1, 1], 641728513], [[8, 1, 1], 873463809], [[12, 1, 1], 582309206], [[16, 1, 1], 935854081], [[30, 1, 1], 432572553], [[1000000, 1, 1], 616898040], [[999983, 1, 1], 307299478], [[999983, 999979, 2], 682864857], [[1000000, 1000000, 1000000], 724028080], [[720720, 1, 1], 205076942], [[97, 97, 97], 754839761]]
fo = run(exe, f"{len(FIXED)}\n" + "".join("%d %d %d\n" % tuple(c) for c, _ in FIXED))
fbad = sum(1 for (c, e), o in zip(FIXED, fo) if str(e) != o) + max(0, len(FIXED) - len(fo))
for (c, e), o in zip(FIXED, fo):
    if str(e) != o: print("FIXED MISMATCH", c, "expected", e, "got", o)
print(f"fixed examples: {len(FIXED)-fbad}/{len(FIXED)} (incl. the 5 official samples)")
random.seed(1); cs = [(random.randint(1, 10**6), random.randint(1, 10**6), random.randint(1, 10**6)) for _ in range(10000)]
inp = f"{len(cs)}\n" + "".join("%d %d %d\n" % c for c in cs)
t = time.time(); subprocess.run([exe], input=inp, capture_output=True, text=True); dt = time.time() - t
print(f"perf random t=1e4: {dt:.2f}s {'OK' if dt <= 3.0 else 'OVER BUDGET'}")
if ref:
    rexe = build(ref, "ref"); random.seed(5); cases = [(m, 1, 1) for m in range(2, 217)]
    cases += [(random.randint(1, 10**6), random.randint(1, 10**6), random.randint(1, 10**6)) for _ in range(4000)]
    pr = [999983, 999979, 999961, 2, 3, 5, 7, 11, 13, 97, 9973]
    cases += [(random.choice(pr), random.choice(pr), random.choice([1, 2, 3, 4, 6, 12, 30, 210, 1000000, 720720])) for _ in range(2000)]
    cases += [(2**random.randint(0, 19), 3**random.randint(0, 11), 5**random.randint(0, 7)) for _ in range(2000)]
    cases = [c for c in cases if c[0] * c[1] * c[2] >= 2]
    inp = f"{len(cases)}\n" + "".join("%d %d %d\n" % c for c in cases)
    a, b = run(exe, inp), run(rexe, inp)
    diff = sum(1 for x, y in zip(a, b) if x != y) + abs(len(a) - len(b))
    print(f"differential vs reference: {len(cases)-diff}/{len(cases)} agree")
