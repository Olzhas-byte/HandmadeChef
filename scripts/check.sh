#!/usr/bin/env bash
# Imports the project and runs the checks. Godot can exit with 0 after a script error, so the log is read too.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.local/bin:$PATH"
mkdir -p build
godot --headless --path . --import 2>&1 | tee build/check.log
# The parts do not need each other, so they run side by side, each with its own saved games.
failed=0
declare -A running
for part in board walk thomas emma kitchen; do
  mkdir -p "build/saves/$part"
  XDG_DATA_HOME="$PWD/build/saves/$part" godot --headless --fixed-fps 60 --path . --script res://tools/test.gd -- "$part" > "build/check-$part.log" 2>&1 &
  running[$part]=$!
done
for part in "${!running[@]}"; do
  wait "${running[$part]}" || failed=1
  grep -q "All checks passed" "build/check-$part.log" || failed=1
  tee -a build/check.log < "build/check-$part.log"
done
if [ "$failed" = 1 ]; then grep -h "^FAIL" build/check-*.log || true; exit 1; fi
if grep -nE "SCRIPT ERROR|Parse Error|Failed to load" build/check.log; then exit 1; fi
