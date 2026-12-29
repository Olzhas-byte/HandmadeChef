#!/usr/bin/env bash
# Turns the game into an Xcode project in build/ios. Runs only on a Mac: in ios.yml and in the TestFlight lane of app-factory.
# BUILD_NUMBER and APPLE_TEAM_ID are set by that lane; without them the project is only good for an unsigned build.
set -euo pipefail
cd "$(dirname "$0")/.."

version=4.8-stable
templates_sha256=b8469c093e25fab3b78c8e3e12474cd962550116ba363eac7bb83adc9c730c78
# GitHub has two kinds of Mac, each with its own queue.
arch="$(uname -m)"
case "$arch" in
  arm64) app_sha256=dfeed8673bc0795672fd895cec7ec0b0a7fe11185b1bff75cfe9883af6f1868a ;;
  x86_64) app_sha256=257f25b6b488a922db01ada7bb417284d77b8655cde27bb7f52a2835db39fdde ;;
  *) echo "No Godot for this Mac: $arch" >&2; exit 1 ;;
esac
home=~/godot

if [ ! -f "$home/ios.zip" ]; then
  mkdir -p "$home"
  base="https://github.com/godotengine/godot/releases/download/$version"
  curl -fsSL --retry 3 -o "$home/templates.tpz" "$base/Godot_v${version}_export_templates.tpz" & templates=$!
  curl -fsSL --retry 3 -o "$home/app.zip" "$base/Godot_v${version}_macos.${arch}.zip"
  wait "$templates"
  echo "$templates_sha256  $home/templates.tpz" | shasum -a 256 --check
  echo "$app_sha256  $home/app.zip" | shasum -a 256 --check
  unzip -q "$home/app.zip" -d "$home"
  unzip -q -j "$home/templates.tpz" templates/version.txt templates/ios.zip -d "$home"
  rm "$home/templates.tpz" "$home/app.zip"
fi

target="$HOME/Library/Application Support/Godot/export_templates/$(cat "$home/version.txt")"
mkdir -p "$target" build/ios
cp "$home/ios.zip" "$home/version.txt" "$target/"

sed -i.bak -e "s/^application\/version=.*/application\/version=\"${BUILD_NUMBER:-1}\"/" \
  -e "s/TEAMID0000/${APPLE_TEAM_ID:-TEAMID0000}/" export_presets.cfg
godot="$home/Godot.app/Contents/MacOS/Godot"
"$godot" --headless --path . --import
"$godot" --headless --path . --export-release iOS build/ios/HandmadeChef.xcodeproj
mv export_presets.cfg.bak export_presets.cfg

plist=build/ios/HandmadeChef/HandmadeChef-Info.plist
# Godot always writes these three, empty. The game uses none of them.
for key in NSCameraUsageDescription NSMicrophoneUsageDescription NSPhotoLibraryUsageDescription; do
  plutil -remove "$key" "$plist"
done
# The game sends nothing anywhere, so it has no encryption to declare. Without this line every build waits for an answer.
plutil -replace ITSAppUsesNonExemptEncryption -bool NO "$plist"
# The App Store shows these on the page of the game. The names under the icon come from project.godot.
plutil -replace CFBundleLocalizations -json '["en","ru"]' "$plist"
# Godot also writes empty reasons to use the camera and so on into the names. The game asks for nothing.
find build/ios -path '*en.lproj/InfoPlist.strings' -exec sed -i '' '/UsageDescription/d' {} +
