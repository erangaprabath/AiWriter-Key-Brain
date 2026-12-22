#!/usr/bin/env python3
"""Marks a grammar run: python3 score.py results.json [cases.json]

Exit code 1 if any case fails, so it can gate a release.
"""
import json, re, sys, os

here = os.path.dirname(os.path.abspath(__file__))
results = json.load(open(sys.argv[1]))
cases = {c["id"]: c for c in json.load(open(sys.argv[2] if len(sys.argv) > 2 else os.path.join(here, "cases.json")))["cases"]}

def norm(t):
    t = t.replace("\u2019", "'").replace("\u2018", "'").replace("\u201c", '"').replace("\u201d", '"')
    return re.sub(r"\s+", " ", t).strip().lower()

def has(text, phrase):
    p = norm(phrase)
    # Whole words at the edges, so "I seen" doesn't match "I seen-ish" and "were" not "where".
    return re.search(r"(?<![\w'])" + re.escape(p).replace(r"\ ", r"\s+") + r"(?![\w'])", text) is not None

def mark(case, output):
    out = norm(output)
    why = []
    if case["kind"] == "keep" and not case["mustContain"]:
        strip = lambda t: norm(t).rstrip(".!?")
        if strip(output) not in [strip(case["input"])] + [strip(a) for a in case.get("acceptOutputs", [])]:
            why.append("changed correct text")
    for group in case["mustContain"]:
        if not any(has(out, option) for option in group):
            why.append("missing " + " / ".join(group))
    for bad in case["mustNotContain"]:
        if has(out, bad):
            why.append("still has '" + bad + "'")
    return why

failed = 0
print(f"Engine: {results['engine']}   Run: {results['date']}\n")
for r in results["results"]:
    case = cases[r["id"]]
    why = [f"error: {r['error'][:120]}"] if r.get("error") else mark(case, r["output"] or "")
    ok = not why
    failed += not ok
    print(f"{'PASS' if ok else 'FAIL'}  {r['id']:<18} {case['input']}")
    print(f"      -> {r.get('output') or ''}")
    if why:
        print(f"      !! {'; '.join(why)}")
total = len(results["results"])
print(f"\n{total - failed}/{total} passed")
sys.exit(1 if failed else 0)
