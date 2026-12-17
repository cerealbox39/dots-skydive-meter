#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
trap 'echo "Setup stopped at line $LINENO. Check the message above."' ERR
if [[ "$(uname -s)" != Darwin ]]; then echo "Requires macOS 14 or newer."; exit 1; fi
if ! xcrun --find swift >/dev/null 2>&1; then
    echo "Install Apple's command line tools, then run setup again."
    xcode-select --install
    exit 1
fi
echo "Building Skydive Meter Dots 2.2…"
bash build-app.sh
app="$PWD/dist/Skydive Meter Dots.app"
test "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$app/Contents/Info.plist")" = org.skydivemeter.dots
for asset in plane wing dot0 dot1 dot2 dot3 caption; do
    test -s "$app/Contents/Resources/SkydiveMeter_SkydiveMeter.bundle/Contents/Resources/${asset}_k.png" || test -s "$app/Contents/Resources/SkydiveMeter_SkydiveMeter.bundle/${asset}_k.png"
done
swift - <<'SWIFT'
import AppKit
for id in ["org.skydivemeter.app","org.skydivemeter.dots"] {
    for app in NSRunningApplication.runningApplications(withBundleIdentifier: id) {
        app.terminate()
    }
}
SWIFT
for attempt in {1..10}; do
    if ! pgrep -x -u "$(id -u)" SkydiveMeter >/dev/null; then break; fi
    sleep 0.5
done
if pgrep -x -u "$(id -u)" SkydiveMeter >/dev/null; then
    echo "Quit Skydive Meter from its parachute menu and run setup again."
    exit 1
fi
dest="$HOME/Applications/Skydive Meter Dots.app"
mkdir -p "$HOME/Applications"
staging=$(mktemp -d "$HOME/Applications/.dots.XXXXXXXX")
ditto "$app" "$staging/Skydive Meter Dots.app"
codesign --verify "$staging/Skydive Meter Dots.app"
if [[ -e "$dest" ]]; then
    backup=$(mktemp -d "$HOME/Applications/Dots-backup.XXXXXXXX")
    mv "$dest" "$backup/"
    echo "Previous Dots copy saved in $backup"
fi
mv "$staging/Skydive Meter Dots.app" "$dest"
rmdir "$staging"
open -n "$dest" --args --dots-demo
echo "Installed $dest. Check the parachute menu for Skydive Meter Dots 2.2. Disable Demo Mode for live usage."
