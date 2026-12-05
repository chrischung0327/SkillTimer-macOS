#!/bin/sh
set -eu
cd "$(dirname "$0")"
app="build/Skill Timer.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/Info.plist"
xcrun swift Tools/AppIcon.swift build/SkillTimer.iconset
iconutil -c icns build/SkillTimer.iconset -o "$app/Contents/Resources/SkillTimer.icns"
xcrun swiftc -swift-version 5 -target arm64-apple-macos14.0 -O Sources/*.swift -o "$app/Contents/MacOS/Skill Timer"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
printf 'Built %s\n' "$app"
