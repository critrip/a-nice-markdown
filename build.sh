#!/bin/zsh
# Builds the release binary and packages "AnyDoc Nice Gui.app" in this folder (ad-hoc signed).
set -e
cd "$(dirname "$0")"

# Universal binary: Apple silicon (arm64) and Intel (x86_64)
swift build -c release --arch arm64 --arch x86_64
BIN="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/AnyDocNiceGui"

APP="AnyDoc Nice Gui.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/AnyDocNiceGui"
cp Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
mkdir -p "$APP/Contents/Resources/Languages"
cp Languages/*.po "$APP/Contents/Resources/Languages/"

codesign --force --deep --sign - "$APP"
echo "✅ Built: $APP"
