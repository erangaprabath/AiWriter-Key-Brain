#!/bin/bash
# Films the 3D key character into the small frame sheets the keyboard plays
# (KeyboardUI/ToolIcons.xcassets/kivo.*). Run again after changing the character.
set -e
cd "$(dirname "$0")/../.."
OUT=$(mktemp -d)
SDK=$(xcrun --sdk macosx --show-sdk-path)
CATALYST="$SDK/System/iOSSupport"
xcrun swiftc -O -target arm64-apple-ios17.0-macabi -sdk "$SDK" \
  -Fsystem "$CATALYST/System/Library/Frameworks" -I "$CATALYST/usr/lib/swift" -L "$CATALYST/usr/lib/swift" \
  Scripts/key_character_film/main.swift \
  AiWriter/Features/KeyCharacter/KeyCharacterScene.swift AiWriter/Features/KeyCharacter/KeyCharacterPose.swift \
  -o "$OUT/film"
"$OUT/film" "$OUT"
for mood in work done oops; do
  cp "$OUT/kivo.$mood.png" "KeyboardUI/ToolIcons.xcassets/kivo.$mood.imageset/kivo.$mood.png"
done
