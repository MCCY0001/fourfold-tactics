#!/usr/bin/env bash
# The template build needs no Gradle project. Keep signing credentials outside this tree.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${ANDROID_HOME:?Set ANDROID_HOME to the Android SDK directory}"
: "${FJ_KEYSTORE:?Set FJ_KEYSTORE to your own release keystore}"
: "${FJ_PASS_FILE:?Set FJ_PASS_FILE to a private file containing its password}"
tools="$ANDROID_HOME/build-tools/${ANDROID_BUILD_TOOLS:-35.0.0}"
engine="${GODOT:-godot}"
version=$(awk -F'"' '/^config\/version=/{print $2}' project.godot)
target="$PWD/build/Fangjing-Android-$version.apk"
mkdir -p build
temp=$(mktemp -d "$PWD/build/android.XXXXXX")
trap 'rm -rf "$temp"' EXIT
"$engine" --headless --import
"$engine" --headless --export-release Android "$temp/game.apk"
"$tools/zipalign" -P 16 -f 4 "$temp/game.apk" "$temp/aligned.apk"
"$tools/apksigner" sign --ks "$FJ_KEYSTORE" --ks-key-alias "${FJ_KEY_ALIAS:-fangjing}" \
  --ks-pass "file:$FJ_PASS_FILE" \
  --out "$temp/release.apk" "$temp/aligned.apk"
"$tools/apksigner" verify --verbose --print-certs "$temp/release.apk"
"$tools/zipalign" -P 16 -c 4 "$temp/release.apk"
mv "$temp/release.apk" "$target"
printf 'APK %s\n' "$target"
