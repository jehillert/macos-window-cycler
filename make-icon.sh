#!/bin/bash
# Redraws Resources/AppIcon.icns. Run it after changing StatusIcon.swift.
set -euo pipefail
cd "$(dirname "$0")"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

swiftc Sources/WindowCycler/StatusIcon.swift Tools/AppIcon/main.swift -o "$work/app-icon"
"$work/app-icon" "$work/AppIcon.iconset"
iconutil --convert icns "$work/AppIcon.iconset" --output Resources/AppIcon.icns
