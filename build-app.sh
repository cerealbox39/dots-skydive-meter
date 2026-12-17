#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
swift build -c release --product SkydiveMeter
bin=$(swift build -c release --show-bin-path)
app="dist/Skydive Meter Dots.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin/SkydiveMeter" "$app/Contents/MacOS/"
ditto "$bin/SkydiveMeter_SkydiveMeter.bundle" "$app/Contents/Resources/SkydiveMeter_SkydiveMeter.bundle"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>org.skydivemeter.dots</string>
<key>CFBundleExecutable</key><string>SkydiveMeter</string>
<key>CFBundleName</key><string>Skydive Meter Dots</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>4</string>
<key>CFBundleShortVersionString</key><string>2.2</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$app"
codesign --verify "$app"
