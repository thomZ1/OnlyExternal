#!/bin/zsh
set -eu
cd "${0:A:h:h}"
mkdir -p build
mode=${2:-full}
flags=(-DINTEGRATION)
case "${1:-}:$mode" in
 simulation:(full|timeout|crash|virtual|stall|reconnect|temporary|confirmed|idle))
    flags+=(-DSIMULATE)
    export OE_FIXTURE=$(mktemp "$PWD/build/fixture.XXXXXX") ;;
 hardware:(full|timeout|crash))
    echo 'This test changes real displays. Quit display managers first.' ;;
 *) echo 'Usage: scripts/check.sh simulation|hardware [full|timeout|crash] (simulation also supports virtual, stall, reconnect, temporary, confirmed, idle)';exit 2 ;;
esac
bin=build/check-"$1"
xcrun clang -Wall -Werror -fobjc-arc -O2 "${flags[@]}" -framework Cocoa -framework Carbon -framework ServiceManagement -framework IOKit Tests/integration.m Sources/Displays.m Sources/Watchdog.m -o "$bin"
"$bin" "$mode"
if [[ $mode == crash ]]; then
    # The test parent exited without cleanup. Inspect the result independently.
    for attempt in {1..40}; do
        if "$bin" observe; then echo 'PASS crash recovery'; exit 0; fi
        sleep 0.25
    done
    echo 'FAIL: panel did not return after crash' >&2
    exit 1
fi
