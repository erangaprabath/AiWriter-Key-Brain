#!/bin/zsh
# Exports the current strings, fills in tr/<lang>.json, imports into the string
# catalogs (Core/Localizable.xcstrings, AiWriter/InfoPlist.xcstrings).
# usage: Localization/merge_all.sh [lang …]   (run from anywhere)
set -e
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
L=${0:A:h}
P=${L:h}
LANGS=(${@:-si ta hi ur bn ml ne ar ja es pt-BR fr de id})
OUT=$(mktemp -d)
cd "$P"
xcodebuild -exportLocalizations -project AiWriter.xcodeproj -localizationPath "$OUT" -sdk iphonesimulator \
  $(for l in $LANGS; do printf -- "-exportLanguage %s " $l; done) >/dev/null 2>&1
for l in $LANGS; do
  python3 -I "$L/json_to_xliff.py" "$OUT/$l.xcloc" "$L/tr/$l.json"
  xcodebuild -importLocalizations -project AiWriter.xcodeproj -localizationPath "$OUT/$l.xcloc" -mergeImport 2>&1 \
    | grep -iE "error|warning" | head -3 || true
done
rm -rf "$OUT"
echo "Imported: $LANGS"
