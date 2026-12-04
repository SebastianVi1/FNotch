#!/bin/sh
# Builds a release FNotch.app in ./build
#
# The now-playing adapter (Vendor/mediaremote-adapter, pinned in its VERSION file) is built as a
# framework that FNotch never loads: /usr/bin/perl loads it in a child process.
set -eu
cd "$(dirname "$0")/.."
swift build -c release
app=build/FNotch.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources/Licenses" "$app/Contents/Frameworks"
cp "$(swift build -c release --show-bin-path)/FNotch" "$app/Contents/MacOS/"
cp Support/Info.plist "$app/Contents/"
cp Support/AppIcon.icns "$app/Contents/Resources/"

vendor=Vendor/mediaremote-adapter
fw="$app/Contents/Frameworks/MediaRemoteAdapter.framework"
mkdir -p "$fw/Versions/A/Resources"
clang -dynamiclib -fobjc-arc -fvisibility=default -arch arm64 -arch x86_64 \
    -mmacosx-version-min=27.0 -I "$vendor/include" -I "$vendor/src" \
    -framework Foundation -framework AppKit -framework UniformTypeIdentifiers \
    -install_name @rpath/MediaRemoteAdapter.framework/Versions/A/MediaRemoteAdapter \
    "$vendor"/src/adapter/env.m "$vendor"/src/adapter/get.m "$vendor"/src/adapter/globals.m \
    "$vendor"/src/adapter/keys.m "$vendor"/src/adapter/now_playing.m "$vendor"/src/adapter/repeat.m \
    "$vendor"/src/adapter/seek.m "$vendor"/src/adapter/send.m "$vendor"/src/adapter/shuffle.m \
    "$vendor"/src/adapter/speed.m "$vendor"/src/adapter/stream.m "$vendor"/src/adapter/commands.m \
    "$vendor"/src/adapter/test.m "$vendor"/src/private/MediaRemote.m \
    "$vendor"/src/utility/Debounce.m "$vendor"/src/utility/helpers.m \
    -o "$fw/Versions/A/MediaRemoteAdapter"
cat > "$fw/Versions/A/Resources/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>MediaRemoteAdapter</string>
    <key>CFBundleIdentifier</key><string>com.vandenbe.MediaRemoteAdapter</string>
    <key>CFBundleName</key><string>MediaRemoteAdapter</string>
    <key>CFBundlePackageType</key><string>FMWK</string>
    <key>CFBundleShortVersionString</key><string>0.1</string>
    <key>CFBundleVersion</key><string>0.1.0</string>
</dict>
</plist>
PLIST
ln -s A "$fw/Versions/Current"
ln -s Versions/Current/MediaRemoteAdapter "$fw/MediaRemoteAdapter"
ln -s Versions/Current/Resources "$fw/Resources"
cp "$vendor/bin/mediaremote-adapter.pl" "$app/Contents/Resources/"
cp "$vendor/LICENSE" "$app/Contents/Resources/Licenses/mediaremote-adapter-LICENSE"

# Sign inside out: the framework first, then the app.
codesign --force --sign - "$fw"
codesign --force --sign - "$app"
echo "Built $app"
