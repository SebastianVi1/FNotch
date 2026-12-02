#!/bin/sh
# Builds a release FNotch.app in ./build
set -eu
cd "$(dirname "$0")/.."
swift build -c release
app=build/FNotch.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
cp "$(swift build -c release --show-bin-path)/FNotch" "$app/Contents/MacOS/"
cp Support/Info.plist "$app/Contents/"
codesign --force --sign - "$app"
echo "Built $app"
