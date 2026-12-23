#!/usr/bin/env python3
"""Marks a To English run: score.py results.json [--all]
Hold-out answers stay hidden (only counted) unless --all is given."""
import json, os, re, sys
here = os.path.dirname(os.path.abspath(__file__))
run = json.load(open(sys.argv[1])); show_all = "--all" in sys.argv
cases = {c["id"]: c for c in json.load(open(os.path.join(here, "cases.json")))["cases"]}
norm = lambda t: re.sub(r"\s+", " ", t.replace("\u2019", "'").replace("\u2018", "'")).strip().lower()
has = lambda t, p: re.search(r"(?<![\w'])" + re.escape(norm(p)) + r"(?![\w'])", t) is not None
tally = {False: [0, 0], True: [0, 0]}
for r in run["results"]:
    c = cases[r["id"].split("#")[0]]; out = norm(r.get("output") or "")
    why = ["error " + r["error"][:80]] if r.get("error") else \
        ["missing " + "/".join(g[:3]) for g in c["mustContain"] if not any(has(out, o) for o in g)] + \
        [f"has '{b}'" for b in c["mustNotContain"] if has(out, b)]
    tally[c["holdout"]][0] += not why; tally[c["holdout"]][1] += 1
    if c["holdout"] and not show_all: continue
    print(f"{'FAIL' if why else 'ok  '} {r['id']:<15} {c['input']}\n       -> {r.get('output')}   [{c['meaning']}]" + (f"  !! {'; '.join(why)}" if why else ""))
print(f"\n{run['engine']}: tuning set {tally[False][0]}/{tally[False][1]}, hold-out {tally[True][0]}/{tally[True][1]}")
