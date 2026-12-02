#!/bin/zsh
# Renders the 10 App Store posters for each language, in both iPhone sizes.
# Run capture.sh first (real app screens per language).
# usage: Marketing/AppStore/render.sh en ja …
# Output: AppStoreScreenshots/<lang>/iPhone 6.3in - 1179x2556/ and iPhone 6.9in - 1320x2868/
set -e
export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}
ROOT=${0:A:h}
P=${ROOT:h:h}
WORK=$(mktemp -d)
cd "$P"
awk '/^#Preview/{exit} {print}' KeyboardUI/BrandLogo.swift > "$WORK/BrandLogo.swift"
xcrun swiftc -O -swift-version 5 -default-isolation MainActor -o "$WORK/render" \
  Marketing/AppStore/Renderer/*.swift \
  Marketing/TikTok/Renderer/Engine.swift Marketing/TikTok/Renderer/Components.swift \
  KeyboardUI/Support/BrandColors.swift KeyboardUI/Theme.swift KeyboardUI/ToolIcon.swift \
  KeyboardUI/KeyboardPalette.swift "$WORK/BrandLogo.swift" $(find Core -name '*.swift')

for lang in ${@:-en ja}; do
  for size in "6.3in 1179 2556" "6.9in 1320 2868"; do
    parts=(${=size}); name=$parts[1]; w=$parts[2]; h=$parts[3]
    dir="AppStoreScreenshots/$lang/iPhone $name - ${w}x${h}"
    mkdir -p "$dir"
    POSTER_LANG=$lang "$WORK/render" "$WORK/$lang-$w" $w $h >/dev/null
    for f in "$WORK/$lang-$w"/*.png; do cp "$f" "$dir/$(basename "$f" .png)_${w}x${h}.png"; done
    echo "rendered $dir"
  done
done

# Plain RGB PNG, 72 dpi, no EXIF or colour tags: the format App Store Connect accepted.
python3 -I - "$P/AppStoreScreenshots" ${@:-en ja} <<'PY'
import sys, os
from PIL import Image
base, langs = sys.argv[1], sys.argv[2:]
for lang in langs:
    for root, _, files in os.walk(os.path.join(base, lang)):
        for f in files:
            if f.endswith(".png"):
                p = os.path.join(root, f)
                im = Image.open(p).convert("RGB")
                Image.frombytes("RGB", im.size, im.tobytes()).save(p, format="PNG", dpi=(72, 72), optimize=True)
PY
rm -rf "$WORK"
