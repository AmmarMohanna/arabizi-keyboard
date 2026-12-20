#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
WORK=$(mktemp -d "$PWD/build/test-dmg.XXXXXX")
cleanup() {
  if [ -e "$WORK/volume/Install Harfi.app" ]; then hdiutil detach -quiet "$WORK/volume" || return; fi
  rm -r "$WORK"
}
trap cleanup EXIT
swiftc -swift-version 6 Apps/HarfiInstaller/{KeyboardPackage,PackageTests}.swift -o "$WORK/check"
hdiutil attach -quiet -readonly -nobrowse -mountpoint "$WORK/volume" dist/Harfi.dmg
codesign --verify --deep --strict "$WORK/volume/Install Harfi.app"
"$WORK/check" "$WORK/volume" "$WORK"
APP="$WORK/Input Methods/ArabiziIME.app"
codesign --verify --deep --strict "$APP"
"$APP/Contents/MacOS/arabizi-engine-check" --wait 60 | tee "$WORK/engine.log"
grep -q 'convert: model ' "$WORK/engine.log"
