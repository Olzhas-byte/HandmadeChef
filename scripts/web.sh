#!/usr/bin/env bash
# Makes the version that plays in a browser, in build/web. Handy to try the game on a phone before TestFlight.
# Needs the web template; the first run fetches it out of Godot's big archive (10 MB of 1.3 GB).
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.local/bin:$PATH"
version=4.8-stable
templates="$HOME/.local/share/godot/export_templates/${version/-/.}"
if [ ! -s "$templates/web_nothreads_release.zip" ]; then
  mkdir -p "$templates"
  python3 tools/fetch_part.py "https://github.com/godotengine/godot/releases/download/$version/Godot_v${version}_export_templates.tpz" \
    "$templates" templates/web_nothreads_release.zip templates/version.txt
fi
rm -rf build/web && mkdir -p build/web && touch build/.gdignore
godot --headless --path . --import >/dev/null 2>&1
godot --headless --path . --export-release Web build/web/game.html > build/web.log 2>&1 || { tail -30 build/web.log; exit 1; }
rm -f build/web/game.html build/web/game*.png
sed -e "s/GAME_WASM_BYTES/$(stat -c %s build/web/game.wasm)/" -e "s/GAME_PCK_BYTES/$(stat -c %s build/web/game.pck)/" web/index.html > build/web/index.html
ls -la build/web
