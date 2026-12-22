#!/bin/sh
# Builds and runs the swipe-typing simulation (see main.swift).
set -e
cd "$(dirname "$0")/../.."
OUT="${TMPDIR:-/tmp}/swipe_simulate"
xcrun swiftc -O -o "$OUT" KeyboardUI/Support/SwipeDecoder.swift KeyboardUI/SwipeWordsData.swift Scripts/swipe_words/main.swift
"$OUT" "$@"
