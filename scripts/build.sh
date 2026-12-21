#!/bin/zsh
set -eu
cd "${0:A:h:h}"
app=build/OnlyExternal.app
mkdir -p "$app/Contents/MacOS"
cp Resources/Info.plist "$app/Contents/"
xcrun clang -O2 -fobjc-arc -Wall -Werror -mmacosx-version-min=13.0 -arch arm64 \
  -framework Cocoa -framework Carbon -framework ServiceManagement -framework IOKit \
  Sources/main.m Sources/Displays.m Sources/Watchdog.m -o "$app/Contents/MacOS/OnlyExternal"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
