#!/usr/bin/env bash
# Run in a disposable profile. No foreground window or graphics device required.
set -euo pipefail
cd "$(dirname "$0")/.."
engine="${GODOT:-godot}"
export FJ_TEST=1
mkdir -p build/logs
"$engine" --headless --import >build/logs/import.log 2>&1 || { tail -40 build/logs/import.log; exit 1; }
if grep -E 'SCRIPT ERROR|^ERROR:' build/logs/import.log; then exit 1; fi
for suite in check effects challenge heroes hero_input vitals upgrade staging touch feedback atelier forge board_models roster playback; do
  log="build/logs/$suite.log"
  "$engine" --headless -s "tests/$suite.gd" --quit-after 5000 >"$log" 2>&1 || { tail -30 "$log"; exit 1; }
  if grep -E 'SCRIPT ERROR|^ERROR:|^FAIL|ERRORS [1-9]' "$log" || ! grep -Eq '^(PASS |[A-Z_]+_OK |(TOUCH|CHECKS|UPGRADE|STAGING) [0-9]+ ERRORS 0)' "$log"; then
    tail -15 "$log"
    exit 1
  fi
  tail -1 "$log"
done
