#!/bin/bash
# Build the self-contained Mac download. Requires the shipped model in models/.
set -euo pipefail
cd "$(dirname "$0")/.."
unset HARFI_NO_MODEL
scripts/build_ime.sh
KEYBOARD="$PWD/build/ArabiziIME.app"
SOURCE=Apps/HarfiInstaller
. "$KEYBOARD/Contents/Resources/model-download.txt"
MODEL="$KEYBOARD/Contents/XPCServices/ArabiziEngineXPC.xpc/Contents/Resources/$MODEL_FILE"
printf '%s  %s\n' "$MODEL_SHA256" "$MODEL" | shasum -a 256 -c
codesign --verify --deep --strict "$KEYBOARD"
VERSION=$(plutil -extract CFBundleShortVersionString raw "$KEYBOARD/Contents/Info.plist")
BUILD=$(plutil -extract CFBundleVersion raw "$KEYBOARD/Contents/Info.plist")
TMP=$(mktemp -d "$PWD/build/dmg.XXXXXX")
trap 'rm -r "$TMP"' EXIT
APP="$TMP/volume/Install Harfi.app"
RES="$APP/Contents/Resources"
mkdir -p "$RES" "$APP/Contents/MacOS" "$TMP/Harfi.iconset" dist
swiftc -swift-version 6 -O -target arm64-apple-macos14.0 "$SOURCE/main.swift" "$SOURCE/KeyboardPackage.swift" \
    -o "$APP/Contents/MacOS/HarfiInstaller"
swift "$SOURCE/Icon.swift" "$TMP/Harfi.iconset"
iconutil -c icns "$TMP/Harfi.iconset" -o "$RES/Harfi.icns"
ditto -c -k --zlibCompressionLevel 0 --keepParent "$KEYBOARD" "$RES/Keyboard.zip"
DIGEST=$(shasum -a 256 "$RES/Keyboard.zip" | cut -d' ' -f1)
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleExecutable</key><string>HarfiInstaller</string>
  <key>CFBundleIdentifier</key><string>com.ammarmohanna.HarfiInstaller</string>
  <key>CFBundleName</key><string>Install Harfi</string>
  <key>CFBundleIconFile</key><string>Harfi.icns</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$BUILD</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSMultipleInstancesProhibited</key><true/>
  <key>KeyboardSHA256</key><string>$DIGEST</string>
</dict></plist>
PLIST
plutil -lint "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"
codesign --verify --deep --strict "$APP"
cp "$SOURCE/Installation Help.txt" "$TMP/volume/"
hdiutil create -quiet -volname Harfi -fs HFS+ -srcfolder "$TMP/volume" -format UDZO -imagekey zlib-level=1 "$TMP/Harfi.dmg"
hdiutil verify -quiet "$TMP/Harfi.dmg"
mv "$TMP/Harfi.dmg" dist/Harfi.dmg
(cd dist && shasum -a 256 Harfi.dmg | tee Harfi.dmg.sha256)
