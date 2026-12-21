#!/bin/zsh
set -eu
cd "${0:A:h:h}"
mkdir -p build
compile_flags=()
if [[ "${2:-}" == virtual && "${1:-}" != simulation ]]; then exit 2; fi
case "${1:-}" in
 simulation) compile_flags=(-DSIMULATE); export OE_FIXTURE="$PWD/build/fixtures.txt" ;;
 hardware) echo 'This test changes real displays. Quit display managers first.' ;;
 *) echo 'Usage: scripts/check.sh simulation|hardware [full|timeout|crash|virtual (simulation only)]';exit 2 ;;
esac
xcrun clang -Wall -Werror -fobjc-arc -O2 "${compile_flags[@]}" -framework Cocoa -framework Carbon -framework ServiceManagement -framework IOKit Tests/integration.m Sources/Displays.m -o build/check-"$1"
exec build/check-"$1" "${2:-full}"
