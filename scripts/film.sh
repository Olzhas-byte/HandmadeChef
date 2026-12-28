#!/usr/bin/env bash
# Films real cutting for a tall 9:16 clip, picture and sound: build/film/<vegetable>.mp4
# Usage: scripts/film.sh tomato [width]      one vegetable per run, runs may go side by side
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.local/bin:$PATH"
kind=$1; width=${2:-720}; height=$((width * 16 / 9))
export MESA_SHADER_CACHE_DIR="$HOME/.cache/shaders-$(grep -m1 -E '^flags' /proc/cpuinfo | md5sum | cut -c1-8)"
mkdir -p "$MESA_SHADER_CACHE_DIR" build/film && touch build/.gdignore
# The film takes its size from the project settings, so it gets a project of its own: links and one changed file.
stage=$(mktemp -d); trap 'rm -rf "$stage"' EXIT
for item in game tools ios .godot; do ln -s "$PWD/$item" "$stage/$item"; done
sed -e "s/viewport_width=.*/viewport_width=$width/" -e "s/viewport_height=.*/viewport_height=$height/" project.godot > "$stage/project.godot"
xvfb-run -a -s "-screen 0 1200x2200x24" godot --path "$stage" --fixed-fps 30 --write-movie "$PWD/build/film/$kind.avi" \
  --rendering-driver opengl3 --resolution "${width}x${height}" --script res://tools/film.gd -- "$kind" > "build/film/$kind.log" 2>&1
ffmpeg -v error -y -i "build/film/$kind.avi" -ss 0.5 -c:v libx264 -crf 18 -pix_fmt yuv420p -c:a aac -b:a 160k "build/film/$kind.mp4"
rm "build/film/$kind.avi"
