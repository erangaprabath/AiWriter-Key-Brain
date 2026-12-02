"""Check tr/<LANG>.json against source.json: every key present, placeholders intact.

usage: python3 -I check.py <LANG>
"""
import json, re, sys, os
here = os.path.dirname(os.path.abspath(__file__))
lang = sys.argv[1]
source = json.load(open(os.path.join(here, "source.json")))
path = os.path.join(here, "tr", f"{lang}.json")
try:
    tr = json.load(open(path))
except Exception as e:
    sys.exit(f"Cannot read {path}: {e}")
PH = re.compile(r"%(?:(\d+)\$)?(@|lld|ld|d|lf|f|%)")
def sig(s):
    out, plain = [], 0
    for m in PH.finditer(s):
        if m.group(2) == "%":
            continue
        pos = m.group(1)
        if pos is None:
            plain += 1; pos = str(plain)
        out.append((int(pos), m.group(2)))
    return sorted(out)
problems = []
keys = {i["key"] for i in source}
for item in source:
    k, src = item["key"], item["source"]
    if k not in tr:
        problems.append(f"MISSING: {k!r}"); continue
    t = tr[k]
    if not isinstance(t, str):
        problems.append(f"NOT A STRING: {k!r}"); continue
    if src.strip() and not t.strip():
        problems.append(f"EMPTY: {k!r}")
    if sig(src) != sig(t):
        problems.append(f"PLACEHOLDERS differ: {k!r}\n   en: {src!r}\n   {lang}: {t!r}")
    if src.count("\n") and not t.count("\n"):
        problems.append(f"LINE BREAK lost: {k!r}")
for k in tr:
    if k not in keys:
        problems.append(f"UNKNOWN KEY (copy keys exactly): {k!r}")
if problems:
    print(f"{len(problems)} problem(s):"); print("\n".join(problems[:80])); sys.exit(1)
same = sum(1 for i in source if tr[i["key"]] == i["source"] and re.search(r"[A-Za-z]{3}", i["source"]))
print(f"OK: {len(source)} strings, {same} identical to English")
