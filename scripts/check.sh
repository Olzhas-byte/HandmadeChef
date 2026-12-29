#!/usr/bin/env bash
# Imports the project and runs the checks. Godot can exit with 0 after a script error, so the log is read too.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.local/bin:$PATH"
mkdir -p build/saves
rm -f build/check-*.log
godot --headless --path . --import 2>&1 | tee build/check.log
# Every line of the game has its English.
python3 tools/words.py || { echo "FAIL  the English is not complete"; exit 1; }
# The parts do not need each other, so four run side by side, each with its own saved games.
# tools/test.gd: does the game work. tools/touching.gd: does nothing go through anything while one cuts, cooks or sits at the counter.
# A part that starts with "en" is played in English.
part() {
  if [ "$1" = en ]; then shift; export SPEAK=en; fi
  local name="${SPEAK:-}${*// /-}"
  name="${name//.gd/}"
  # Always a new game: otherwise the spices run out after a few runs.
  rm -rf "build/saves/${name:?}"
  mkdir -p "build/saves/$name"
  XDG_DATA_HOME="$PWD/build/saves/$name" godot --headless --fixed-fps 60 --path . --script "res://tools/$1" -- "${@:2}" > "build/check-$name.log" 2>&1 < /dev/null || true
  grep -q "All checks passed" "build/check-$name.log" || echo "FAIL  the part $name did not pass" >> "build/check-$name.log"
}
export -f part
xargs -P 4 -I{} bash -c 'part {}' <<'END'
test.gd kitchen music pour
test.gd finger buzz
en test.gd finger
en test.gd learn
test.gd salad eggs soup
test.gd pasta borscht baursak
test.gd tomato_eggs
test.gd pancakes
test.gd ramen
test.gd board
test.gd walk
test.gd learn
test.gd feast
test.gd trial
test.gd thomas
test.gd emma
test.gd mei leo
test.gd sofi nora
test.gd oscar emma2
test.gd thomas2 aya
test.gd again_sofi again_mei again_leo
test.gd again_thomas again_emma
test.gd again_nora again_oscar again_aya
touching.gd carrot dough
touching.gd cucumber beet cabbage
touching.gd potato onion tomato
touching.gd thomas
touching.gd emma
touching.gd sofi mei
touching.gd leo nora
touching.gd oscar aya
touching.gd feast
touching.gd borscht soup
touching.gd salad eggs
touching.gd pasta baursak
touching.gd scallion strawberry banana
touching.gd naruto boiled
touching.gd tomato_eggs
touching.gd pancakes ramen
END
cat build/check-*.log | tee -a build/check.log
if grep -E "^FAIL" build/check-*.log; then exit 1; fi
if grep -nE "SCRIPT ERROR|Parse Error|Failed to load" build/check.log; then exit 1; fi
