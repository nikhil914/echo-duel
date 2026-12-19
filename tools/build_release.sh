#!/usr/bin/env bash
# Builds the Google Play bundle with the "Android Play" preset (Gradle build,
# Android App Bundle, target SDK 36).
# Usage: tools/build_release.sh [out.aab]   (set GODOT if it is not on PATH)
#
# Needs Godot 4.6.3 with its Android export templates, an Android SDK and
# JDK 17 set in Editor Settings > Export > Android (or ANDROID_HOME and
# JAVA_HOME on a fresh machine). The Android build template is installed into
# android/ on the first run.
#
# The upload key comes only from the environment:
#   GODOT_ANDROID_KEYSTORE_RELEASE_PATH      keystore file
#   GODOT_ANDROID_KEYSTORE_RELEASE_USER      key alias
#   GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD  keystore password (the key must use the same one)
# Without them the script stops. PLAY_BUILD=debug builds a bundle signed with a
# throwaway debug key instead, to check the export works. Play rejects that one.
#
# The version name is config/version in project.godot and the version code is
# derived from it (1.7.0 becomes 10700), so bump only config/version.
# The GUT suite and boot check run first; SKIP_TESTS=1 skips them.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
out=${1:-build/echo-duel.aab}
mode=${PLAY_BUILD:-release}
preset="Android Play"

case "$mode" in
  release | debug) ;;
  *) echo "PLAY_BUILD must be release or debug, got '$mode'" >&2; exit 1 ;;
esac

if [ "$mode" = release ]; then
  missing=()
  for var in GODOT_ANDROID_KEYSTORE_RELEASE_PATH GODOT_ANDROID_KEYSTORE_RELEASE_USER GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD; do
    if [ -z "${!var:-}" ]; then missing+=("$var"); fi
  done
  if [ ${#missing[@]} -gt 0 ]; then
    echo "No upload key. Set ${missing[*]}." >&2
    echo "To only check that the export works, run with PLAY_BUILD=debug." >&2
    exit 1
  fi
  if [ ! -f "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH" ]; then
    echo "Keystore not found: $GODOT_ANDROID_KEYSTORE_RELEASE_PATH" >&2
    exit 1
  fi
  # A release export fails when debug keystore variables are set in the same shell.
  for var in GODOT_ANDROID_KEYSTORE_DEBUG_PATH GODOT_ANDROID_KEYSTORE_DEBUG_USER GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD; do
    if [ -n "${!var:-}" ]; then
      echo "Unset $var for a release build." >&2
      exit 1
    fi
  done
elif [ -z "${GODOT_ANDROID_KEYSTORE_DEBUG_PATH:-}" ]; then
  ks=build/play-debug.keystore
  mkdir -p build
  if [ ! -f "$ks" ]; then
    keytool -genkeypair -noprompt -keystore "$ks" -storetype PKCS12 \
      -storepass android -keypass android -alias androiddebugkey \
      -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=Android,C=US" > /dev/null
  fi
  export GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$PWD/$ks"
  export GODOT_ANDROID_KEYSTORE_DEBUG_USER=androiddebugkey
  export GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD=android
fi

version=$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)
IFS=. read -r major minor patch <<< "${version%%-*}"
if ! [[ "$major" =~ ^[0-9]+$ && "$minor" =~ ^[0-9]+$ && "${patch:-0}" =~ ^[0-9]+$ ]] \
  || [ $((10#$minor)) -gt 99 ] || [ $((10#${patch:-0})) -gt 99 ]; then
  echo "config/version '$version' must look like 1.2.3 with minor and patch below 100" >&2
  exit 1
fi
code=$((10#$major * 10000 + 10#$minor * 100 + 10#${patch:-0}))

index=$(awk -v want="name=\"$preset\"" '/^\[preset\.[0-9]+\]$/ { i = $0; gsub(/[^0-9]/, "", i) } $0 == want { print i; exit }' export_presets.cfg)
if [ -z "$index" ]; then
  echo "No \"$preset\" preset in export_presets.cfg" >&2
  exit 1
fi
awk -v section="[preset.$index.options]" -v code="$code" '
  /^\[/ { inside = ($0 == section) }
  inside && /^version\/code=/ { $0 = "version/code=" code }
  inside && /^version\/name=/ { $0 = "version/name=\"\"" }
  { print }
' export_presets.cfg > export_presets.cfg.tmp
mv export_presets.cfg.tmp export_presets.cfg
echo "Version $version, code $code"

if [ "${SKIP_TESTS:-}" != 1 ]; then
  GODOT="$GODOT" tools/test.sh
fi

mkdir -p "$(dirname "$out")"
rm -f "$out"
"$GODOT" --headless --path . --import > /dev/null 2>&1 || true
"$GODOT" --headless --path . --install-android-build-template "--export-$mode" "$preset" "$out"
test -s "$out"
echo "$out"
