#!/bin/bash
# Redraws the animation in the README, docs/images/demo.gif.
set -euo pipefail
cd "$(dirname "$0")"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

swiftc Tools/Demo/main.swift -o "$work/demo"
"$work/demo" docs/images/demo.gif
