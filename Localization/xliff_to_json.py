"""Read one exported .xcloc and write the strings to translate as JSON.

usage: python3 -I xliff_to_json.py <lang.xcloc> <out.json>
Each item: {"key": "<file>|<id>", "source": "...", "note": "..."}.
Only the app's string catalogs (Core/Localizable, AiWriter/InfoPlist) are included.
"""
import json, sys, glob, os
import xml.etree.ElementTree as ET
X = "urn:oasis:names:tc:xliff:document:1.2"
xcloc, out = sys.argv[1], sys.argv[2]
xliff = glob.glob(os.path.join(xcloc, "Localized Contents", "*.xliff"))[0]
root = ET.parse(xliff).getroot()
items = []
for f in root.findall(f"{{{X}}}file"):
    original = f.get("original")
    if original not in ("Core/Localizable.xcstrings", "AiWriter/InfoPlist.xcstrings"):
        continue
    for unit in f.iter(f"{{{X}}}trans-unit"):
        if unit.get("translate") == "no" or unit.get("id") in ("CFBundleName", "CFBundleDisplayName"):
            continue
        note = unit.find(f"{{{X}}}note")
        items.append({"key": f"{original}|{unit.get('id')}",
                      "source": unit.find(f"{{{X}}}source").text or "",
                      "note": (note.text or "") if note is not None else ""})
json.dump(items, open(out, "w"), ensure_ascii=False, indent=1)
print(len(items), "strings")
