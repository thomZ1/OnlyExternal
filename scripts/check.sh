#!/bin/zsh
set -eu
cd "${0:A:h:h}"
mkdir -p build
mode=${2:-full}
flags=(-DINTEGRATION)
case "${1:-}:$mode" in
 simulation:(all|full|timeout|crash|virtual|stall|reconnect|temporary|confirmed|idle|power|trial-change))
    flags+=(-DSIMULATE) ;;
 hardware:(full|timeout|crash))
    echo 'This test changes real displays. Quit display managers first.' ;;
 *) echo 'Usage: scripts/check.sh simulation [all|scenario] or hardware [full|timeout|crash]';exit 2 ;;
esac

source scripts/compiler.zsh
run=$(mktemp -d "$PWD/build/check.XXXXXX")
bin=$run/check
compile_oe "${flags[@]}" Tests/integration.m -o "$bin"

run_case() {
    export OE_FIXTURE="$run/$1.fixture"
    "$bin" "$1" || return 1
    if [[ $1 == crash ]]; then
        # Check recovery from a third process after the parent exited abruptly.
        for attempt in {1..40}; do
            if "$bin" observe; then echo 'PASS crash recovery'; return 0; fi
            sleep 0.25
        done
        echo 'FAIL: panel did not return after crash' >&2
        return 1
    fi
}
if [[ $mode != all ]]; then
    run_case "$mode"
    exit
fi
# Cases have separate files, preference domains and helpers. No real hotkeys.
run_group() {
    local -a jobs
    local name failed=0 i=1
    for name in "$@"; do
        run_case "$name" > "$run/$name.log" 2>&1 &
        jobs+=($!)
    done
    for name in "$@"; do
        if wait "${jobs[$i]}"; then
            echo "PASS $name"
            if [[ $name == idle ]]; then cat "$run/$name.log"; fi
        else
            echo "FAIL $name"
            cat "$run/$name.log"
            failed=1
        fi
        i=$((i+1))
    done
    return $failed
}
run_group full virtual reconnect temporary
run_group timeout stall confirmed crash
run_group idle power trial-change
