#!/usr/bin/env bash
# Runs the GUT suite, then boots the game headless for 600 frames and fails on
# any engine error or warning.
# Usage: tools/test.sh   (set GODOT to the Godot 4.6.3 binary if it is not on PATH)
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
"$GODOT" --headless --path . --import > /dev/null 2>&1 || true
"$GODOT" --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit -glog=1
boot=$("$GODOT" --headless --path . --quit-after 600 2>&1)
if grep -E "ERROR|WARNING|SCRIPT ERROR" <<< "$boot"; then
  echo "boot check failed" >&2
  exit 1
fi
echo "boot ok"
