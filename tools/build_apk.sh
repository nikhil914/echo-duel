#!/usr/bin/env bash
# Exports an unsigned APK using the Android preset. Needs Godot 4.6.3 with its
# Android export templates installed. Sign the result with zipalign and
# apksigner before installing it.
# Usage: tools/build_apk.sh [output.apk] [release|debug]   (set GODOT if it is not on PATH)
# debug uses the debug template, so the app is debuggable and logs to logcat.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
out=${1:-build/echo-duel-unsigned.apk}
mode=${2:-release}
case "$mode" in
  release | debug) ;;
  *) echo "mode must be release or debug, got '$mode'" >&2; exit 1 ;;
esac
mkdir -p "$(dirname "$out")"
"$GODOT" --headless --path . --import > /dev/null 2>&1 || true
"$GODOT" --headless --path . "--export-$mode" Android "$out"
test -s "$out"
echo "$out"
