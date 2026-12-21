#!/bin/bash
set -eu
cd "$(dirname "$0")"
app="build/Codex Usage Mini.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Sources/Info.plist "$app/Contents/"
cp Sources/read.py "$app/Contents/Resources/"
swiftc -parse-as-library Sources/Meter.swift -o "$app/Contents/MacOS/Meter"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
