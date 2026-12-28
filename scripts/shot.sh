#!/usr/bin/env bash
# Draws a scene without a graphics card and saves a picture.
# Usage: scripts/shot.sh build/shot.png              the kitchen
#        scripts/shot.sh build/shot.png play         a whole dish, a picture of every step
#        scripts/shot.sh build/shot.png play carrot  only the first vegetable
#        scripts/shot.sh build/shot.png play salad   another dish
# SIZE=844x390 before it draws smaller pictures, four times faster.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.local/bin:$PATH"
mkdir -p build
# Shaders are compiled for the processor at hand. A cloud session can wake up on another one,
# where the old cache ends in "Illegal instruction", so every processor gets its own.
export MESA_SHADER_CACHE_DIR="$HOME/.cache/shaders-$(grep -m1 -E '^flags' /proc/cpuinfo | md5sum | cut -c1-8)"
mkdir -p "$MESA_SHADER_CACHE_DIR"
xvfb-run -a -s "-screen 0 3000x1400x24" \
  godot --path . --fixed-fps 60 --audio-driver Dummy --rendering-driver opengl3 --resolution "${SIZE:-1688x780}" \
  --script res://tools/shot.gd -- "$@"
