#!/usr/bin/env bash
# Draws a scene without a graphics card and saves a picture.
# Usage: scripts/shot.sh [build/shot.png] [res://game/kitchen.tscn]
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.local/bin:$PATH"
mkdir -p build
xvfb-run -a -s "-screen 0 1280x1800x24" \
  godot --path . --audio-driver Dummy --rendering-driver opengl3 --resolution 780x1688 \
  --script res://tools/shot.gd -- "$@"
