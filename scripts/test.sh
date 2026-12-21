#!/bin/zsh
set -eu
cd "${0:A:h:h}"
scripts/verify.sh
for scenario in full virtual timeout stall confirmed crash reconnect temporary; do
    echo "Checking $scenario"
    scripts/check.sh simulation "$scenario"
done
