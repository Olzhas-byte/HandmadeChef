#!/usr/bin/env bash
# Draws a scene without a graphics card and saves a picture.
# Usage: scripts/shot.sh build/shot.png              the kitchen
#        scripts/shot.sh build/shot.png play         a whole dish, a picture of every step
#        scripts/shot.sh build/shot.png play carrot  only the first vegetable
#        scripts/shot.sh build/shot.png play salad   another dish
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.local/bin:$PATH"
mkdir -p build
xvfb-run -a -s "-screen 0 2600x1300x24" \
  godot --path . --fixed-fps 60 --audio-driver Dummy --rendering-driver opengl3 --resolution 1688x780 \
  --script res://tools/shot.gd -- "$@"
