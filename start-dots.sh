#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
if [[ "$(uname -s)" != Darwin ]]; then
    echo "Skydive Meter Dots requires macOS 14 or later." >&2
    exit 1
fi
if pgrep -x -u "$(id -u)" SkydiveMeter >/dev/null; then
    echo "Quit the running Skydive Meter from its parachute menu, then run this script again." >&2
    exit 1
fi
bash build-app.sh
app="$PWD/dist/Skydive Meter Dots.app"
echo "Starting Skydive Meter Dots 2.2 in Demo Mode"
open -n "$app" --args --dots-demo
