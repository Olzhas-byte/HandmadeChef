#!/usr/bin/env bash
# Imports the project and runs the checks. Godot can exit with 0 after a script error, so the log is read too.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.local/bin:$PATH"
mkdir -p build
godot --headless --path . --import 2>&1 | tee build/check.log
godot --headless --fixed-fps 60 --path . --script res://tools/test.gd 2>&1 | tee -a build/check.log
if grep -nE "SCRIPT ERROR|Parse Error|Failed to load" build/check.log; then exit 1; fi
