#!/bin/zsh
set -eu
cd "${0:A:h:h}"
scripts/verify.sh
scripts/check.sh simulation all
