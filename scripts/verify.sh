#!/bin/zsh
set -eu
cd "${0:A:h:h}"
scripts/build.sh
plutil -lint Resources/Info.plist
clang -Wall -Werror Tests/policy.c -o build/policy
build/policy
