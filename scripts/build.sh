#!/bin/zsh
set -eu
cd "${0:A:h:h}"
app=build/OnlyExternal.app
mkdir -p "$app/Contents/MacOS"
cp Resources/Info.plist "$app/Contents/"
source scripts/compiler.zsh
compile_oe Sources/main.m -o "$app/Contents/MacOS/OnlyExternal"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
