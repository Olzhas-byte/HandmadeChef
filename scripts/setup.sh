#!/usr/bin/env bash
# Installs what the game needs on Linux: a Claude cloud session or a GitHub runner.
# Safe to run again: it skips what is already there.
set -euo pipefail

# The session-start hook also fires on the owner's laptop. Do nothing there.
if [ "$(uname -s)" != Linux ]; then exit 0; fi

version=4.8-stable
sha256=df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893
file="Godot_v${version}_linux.x86_64"
bin="$HOME/.local/bin"
as_root=""
if [ "$(id -u)" != 0 ]; then as_root=sudo; fi

install_godot() {
  if [ -x "$bin/godot" ] && "$bin/godot" --version 2>/dev/null | grep -q "^${version%-*}\.stable"; then return; fi
  local tmp
  tmp="$(mktemp -d)"
  curl -fsSL --retry 3 -o "$tmp/godot.zip" \
    "https://github.com/godotengine/godot/releases/download/$version/$file.zip"
  echo "$sha256  $tmp/godot.zip" | sha256sum --check --quiet
  unzip -q "$tmp/godot.zip" -d "$tmp"
  mkdir -p "$bin"
  install -m 755 "$tmp/$file" "$bin/godot"
  rm -rf "$tmp"
}

# A virtual screen and software OpenGL, so pictures can be drawn without a graphics card.
install_screen() {
  if command -v xvfb-run >/dev/null && [ -e /usr/lib/x86_64-linux-gnu/dri/swrast_dri.so ]; then return; fi
  $as_root apt-get update -qq
  $as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends \
    xvfb xauth libgl1 libgl1-mesa-dri libegl1 libxcursor1 libxinerama1 libxrandr2 libxi6 libxkbcommon0 fontconfig >/dev/null
}

install_screen & screen=$!
install_godot
wait "$screen"

if [ -n "${CLAUDE_ENV_FILE:-}" ]; then echo "export PATH=\"$bin:\$PATH\"" >> "$CLAUDE_ENV_FILE"; fi
if [ -n "${GITHUB_PATH:-}" ]; then echo "$bin" >> "$GITHUB_PATH"; fi
echo "Godot $("$bin/godot" --version) is ready."
