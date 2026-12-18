#!/usr/bin/env python3
"""Positional compare for Q1 / Q2 / Q3 / Q4 / Q11.
usage:
  compare_list.py Q3  "1, 10, 13, ..."
  compare_list.py Q1  "1. causal effect, 2. baseline, ..."
  compare_list.py Q2  "yes, no, yes"
partial = matches / items; strict = all match."""
import json, os, re, sys
keys = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "answer_keys.json")))
q = sys.argv[1].upper()
name = {"Q1": "Q1_20_items", "Q2": "Q2_3_items", "Q3": "Q3_24_items", "Q4": "Q4_30_items", "Q11": "Q11_29_items"}[q]
key = keys[name]
raw = sys.argv[2]
if q == "Q1":
    parts = re.split(r",\s*(?=\d+\.)", raw.strip())
    cand = [re.sub(r"^\d+\.\s*", "", p).strip().strip("*").lower() for p in parts]
    key = [k.lower() for k in key]
elif q == "Q2":
    cand = [w.strip().strip("*").lower() for w in re.split(r"[,\s]+", raw.strip()) if w.strip("*")]
else:
    cand = [int(x) for x in raw.replace(",", " ").split()]
bad = [(i + 1, k, c) for i, (k, c) in enumerate(zip(key, cand)) if k != c]
miss = max(0, len(key) - len(cand))
ok = len(key) - len(bad) - miss
print(f"{q}: {ok}/{len(key)} match (len cand={len(cand)}, len key={len(key)})  partial={ok/len(key):.4f}  strict={int(ok==len(key))}")
for b in bad: print("  pos %d: key=%s cand=%s" % b)
if miss: print(f"  {miss} positions missing")
