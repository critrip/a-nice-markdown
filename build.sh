#!/bin/zsh
# Builds the release binary and packages "AnyDoc Nice Gui.app" in this folder (ad-hoc signed).
set -e
cd "$(dirname "$0")"

swift build -c release

APP="AnyDoc Nice Gui.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/AnyDocNiceGui "$APP/Contents/MacOS/AnyDocNiceGui"
cp Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

codesign --force --deep --sign - "$APP"
echo "✅ Built: $APP"
