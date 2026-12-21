#!/bin/zsh
set -eu
cd "${0:A:h:h}"
scripts/build.sh
cd build
archive=OnlyExternal-$(plutil -extract CFBundleShortVersionString raw OnlyExternal.app/Contents/Info.plist)-arm64.zip
ditto -c -k --keepParent --norsrc OnlyExternal.app "$archive"
shasum -a 256 "$archive" > SHA256SUMS
cat SHA256SUMS
