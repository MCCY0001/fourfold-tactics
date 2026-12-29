#!/usr/bin/env bash
# The template build needs no Gradle project. Keep signing credentials outside this tree.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${ANDROID_HOME:?Set ANDROID_HOME to the Android SDK directory}"
: "${FOURFOLD_TACTICS_KEYSTORE:?Set FOURFOLD_TACTICS_KEYSTORE to your own release keystore}"
: "${FOURFOLD_TACTICS_PASS_FILE:?Set FOURFOLD_TACTICS_PASS_FILE to a private file containing its password}"
tools="$ANDROID_HOME/build-tools/${ANDROID_BUILD_TOOLS:-35.0.0}"
engine="${GODOT:-godot}"
version=$(awk -F'"' '/^config\/version=/{print $2}' project.godot)
target="$PWD/build/FourfoldTactics-Android-$version.apk"
mkdir -p build
temp=$(mktemp -d "$PWD/build/android.XXXXXX")
trap 'rm -rf "$temp"' EXIT
"$engine" --headless --import
"$engine" --headless --export-release Android "$temp/game.apk"
"$tools/zipalign" -P 16 -f 4 "$temp/game.apk" "$temp/aligned.apk"
alias_args=()
if [[ -n "${FOURFOLD_TACTICS_KEY_ALIAS:-}" ]]; then
  alias_args=(--ks-key-alias "$FOURFOLD_TACTICS_KEY_ALIAS")
fi
"$tools/apksigner" sign --ks "$FOURFOLD_TACTICS_KEYSTORE" "${alias_args[@]}" \
  --ks-pass "file:$FOURFOLD_TACTICS_PASS_FILE" \
  --out "$temp/release.apk" "$temp/aligned.apk"
"$tools/apksigner" verify --verbose --print-certs "$temp/release.apk"
"$tools/zipalign" -P 16 -c 4 "$temp/release.apk"
mv "$temp/release.apk" "$target"
printf 'APK %s\n' "$target"
