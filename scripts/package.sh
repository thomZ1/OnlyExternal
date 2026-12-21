#!/bin/zsh
set -euo pipefail
cd "${0:A:h:h}"
if [[ $(git branch --show-current) != main || -n $(git status --porcelain) ]]; then
    echo 'Release packaging requires a clean main checkout.' >&2
    exit 1
fi
mkdir -p build
out=$PWD/build
source_dir=$(mktemp -d "$out/release.XXXXXX")
commit=$(git rev-parse HEAD)
git archive "$commit" | tar -xf - -C "$source_dir"
cd "$source_dir"
version=$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)
archive=OnlyExternal-$version-arm64.zip
for guide in README.md README.zh-CN.md; do
    grep -Fq "/download/v$version/$archive" "$guide"
    grep -Fq "/download/v$version/SHA256SUMS" "$guide"
done
scripts/test.sh
cd build
app=OnlyExternal.app
[[ $(lipo -archs "$app/Contents/MacOS/OnlyExternal") == arm64 ]]
ditto -c -k --keepParent --norsrc "$app" "$archive"
ditto -x -k "$archive" unpacked
codesign --verify --strict --deep "unpacked/$app"
cmp "$app/Contents/MacOS/OnlyExternal" "unpacked/$app/Contents/MacOS/OnlyExternal"
shasum -a 256 "$archive" > SHA256SUMS
shasum -a 256 -c SHA256SUMS
cp "$archive" SHA256SUMS "$out/"
echo "Packaged $commit from $source_dir"
cat SHA256SUMS
