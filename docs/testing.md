# Verification notes

## 0.2.0

Run `./scripts/test.sh` from a logged-in macOS session. It builds and verifies the arm64 bundle, checks policy, and runs simulated multi-monitor, manual virtual output, timeout, stalled parent, accepted trial, parent crash, reconnect, temporary-ID, interrupted trial, simulated sleep/wake and idle cases. The helper is a real child process. Its display backend shares a power-state file with the test parent. The crash observer checks recovery in a third process. No default test calls the real display setter.

The current release has **simulation coverage for switching and recovery**. The earlier hardware checks below are historical. Repeat cable removal, multi-monitor confirmation, sleep/wake, login and background shortcuts on actual hardware before relying on them.

### Idle check measurement

In a 12-second simulation starting 300 ms after launch with two unverified monitors, the fixed 650 ms timer made 19 checks. The notification-driven version made 3, including the initial settling period. This measures controller callbacks, not battery drain. The controller retains a 650 ms safety interval while managing the panel. The helper checks independently about every 300 ms. Reproduce with `scripts/check.sh simulation idle`.

The README images are AppKit controls rendered with a simulated G27Q Pro. They demonstrate the UI only.

## Hardware and simulation record through 0.1.2

The macOS 13 deployment target is a build setting. Hardware coverage is limited to one Apple silicon MacBook Pro (M1 Pro) on macOS 27.2.1 and a G27Q Pro at 2560 × 1440, 144 Hz.

| Scenario | Evidence |
| --- | --- |
| Extended desktop with built-in as primary | Hardware. Only the external output remained, became primary, then the built-in display returned on restore. |
| Built-in mirrors external | Hardware. Trial timeout restored the mirror relationship. |
| First verification, Chinese / English controls | Installed ZIP. Triggered the trial from the control window, accepted on the external screen, checked manual restore and automatic switching at relaunch. |
| Toggle and restore keys | Passed with the app window focused. Background delivery through another app remains unverified. |
| First-use timeout and process loss | Hardware. An unanswered trial restored the panel. A test parent called _exit without cleanup and the independent helper restored the panel. |
| Sleep / wake | Simulated notifications with real displays, no physical sleep cycle. |
| Multiple monitors | Simulated two outputs, removed one, removed the last, reconnected in reverse order. No physical dual-monitor test. |
| Physical unplug | In 0.1.0 the panel stayed dark until reconnection on one test. The binary was withdrawn. 0.1.1 checks for an active, awake display and requests display wake after losing the outputs. Wired unplug and automatic panel recovery were subsequently confirmed by the tester on the setup above. |
| Virtual monitor | Manual off, restore and repeat off tested on one active virtual desktop. Disconnecting a remote client may leave the output online. |
| Login item | Uses SMAppService. Registration, approval and a full login cycle have not been tested. |

The helper watches the selected and previously verified outputs present at switch time. If all are replaced while docked, it can restore the panel even when a new monitor is present. Recheck the selection in OE. Do not run two utilities managing the internal panel simultaneously.

## Developer checks

Run from the repository root. Policy checks do not change displays.

```sh
scripts/build.sh
clang -Wall -Werror Tests/policy.c -o build/policy && build/policy
build/OnlyExternal.app/Contents/MacOS/OnlyExternal --status
```

Run the simulation in an interactive macOS session. The test build uses synthetic outputs and no display setter.

```sh
scripts/check.sh simulation
scripts/check.sh simulation virtual
```

**Hardware tests change real display settings.** Save work, quit OnlyExternal and any other display manager, open the lid, and connect a working external monitor. Stay at the laptop. The crash case deliberately exits the test parent. Check that the internal display returns within a few seconds.

```sh
scripts/check.sh hardware full
scripts/check.sh hardware timeout
scripts/check.sh hardware crash
build/OnlyExternal.app/Contents/MacOS/OnlyExternal --status
```

For a manual test, try a physical disconnect and reconnect, then test normal exit, a full sleep cycle and an actual login. When reporting failures include the macOS and chip versions, the connection type, display layout and recovery steps. Omit personal data and monitor serial numbers.
