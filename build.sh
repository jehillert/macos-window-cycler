#!/bin/bash
# Tests, builds, and signs "build/macos-window-cycler.app".
set -euo pipefail
cd "$(dirname "$0")"

app="build/macos-window-cycler.app"

swift test --quiet
swift build -c release

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp .build/release/WindowCycler "$app/Contents/MacOS/"
cp Resources/Info.plist "$app/Contents/"
cp Resources/AppIcon.icns "$app/Contents/Resources/"

# A real signing identity keeps the Accessibility permission across rebuilds.
# Without one, fall back to an ad hoc signature ("-").
identity=$(security find-identity -v -p codesigning | awk '/Developer ID Application|Apple Development/ {print $2; exit}')
codesign --force --options runtime --sign "${identity:--}" "$app"

echo "Built $PWD/$app"
