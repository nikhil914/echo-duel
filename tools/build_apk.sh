#!/usr/bin/env bash
# Exports an unsigned release APK to build/echo-duel-unsigned.apk using the
# Android preset. Needs Godot 4.6.3 with its Android export templates installed.
# Sign the result with zipalign and apksigner before installing it.
# Usage: tools/build_apk.sh [output.apk]   (set GODOT if it is not on PATH)
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
out=${1:-build/echo-duel-unsigned.apk}
mkdir -p "$(dirname "$out")"
"$GODOT" --headless --path . --import > /dev/null 2>&1 || true
"$GODOT" --headless --path . --export-release Android "$out"
test -s "$out"
echo "$out"
