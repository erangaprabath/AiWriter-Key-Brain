"""Put translations (JSON {"<file>|<id>": "translation"}) into an exported .xcloc.

usage: python3 -I json_to_xliff.py <lang.xcloc> <translations.json>
"""
import json, sys, glob, os
import xml.etree.ElementTree as ET
X = "urn:oasis:names:tc:xliff:document:1.2"
ET.register_namespace("", X)
xcloc, tr_path = sys.argv[1], sys.argv[2]
translations = json.load(open(tr_path))
xliff = glob.glob(os.path.join(xcloc, "Localized Contents", "*.xliff"))[0]
tree = ET.parse(xliff); root = tree.getroot()
# Safety net: the keyboard's Info.plist strings belong in
# AiWriterKeyboard/InfoPlist.xcstrings. If Xcode ever offers them as
# Core/InfoPlist.xcstrings instead (Core is in both targets, so that file would
# clash with the app's AiWriter/InfoPlist.xcstrings), leave them out.
for f in list(root.findall(f"{{{X}}}file")):
    if f.get("original") == "Core/InfoPlist.xcstrings":
        root.remove(f)
done = missing = 0
for f in root.findall(f"{{{X}}}file"):
    original = f.get("original")
    for unit in f.iter(f"{{{X}}}trans-unit"):
        key = f"{original}|{unit.get('id')}"
        if key not in translations:
            if original in ("Core/Localizable.xcstrings", "AiWriter/InfoPlist.xcstrings") and unit.get("translate") != "no":
                missing += 1
            continue
        target = unit.find(f"{{{X}}}target")
        if target is None:
            source = unit.find(f"{{{X}}}source")
            target = ET.Element(f"{{{X}}}target")
            unit.insert(list(unit).index(source) + 1, target)
        target.text = translations[key]
        target.set("state", "translated")
        done += 1
tree.write(xliff, encoding="UTF-8", xml_declaration=True)
print(f"{os.path.basename(xliff)}: {done} translated, {missing} missing")
