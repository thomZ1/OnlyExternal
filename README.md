# OnlyExternal
> **Testing notice** · Version 0.1.0 had a failed unplug recovery. Retest of 0.1.1 is pending. Keep a working monitor nearby. [Recovery instructions](docs/recovery.md)


**Use your external monitors with the MacBook lid open.** Verify a monitor once, then let the Mac switch to external-only mode when you connect it. Keep the built-in keyboard, camera and trackpad within reach.

[简体中文](README.zh-CN.md) · [Download v0.1.1 preview](https://github.com/thomZ1/OnlyExternal/releases/tag/v0.1.1) · [Testing and limitations](docs/testing.md) · [Report an issue](https://github.com/thomZ1/OnlyExternal/issues)

Apple silicon · macOS 13+ build target · Native menu bar app · MIT

## First use

1. Quit any other app managing the built-in display. Save your work. Connect a physical monitor and check it shows a usable desktop. Extended mode works even when the MacBook is the main display. In mirror mode, choose the external monitor as the mirror source.
2. Launch OnlyExternal and choose **Try external only…**. The built-in screen temporarily disconnects. Confirm **Keep & remember** on the external monitor within 15 seconds. If you see nothing, wait for automatic recovery.
3. Subsequent connections to a verified monitor can switch automatically. Unplug the last verified display to bring the internal panel back. Reopen the app from Finder to access the controls if the **OE** menu is hidden.

OnlyExternal uses a private macOS display API to disconnect the internal panel for the current login session. The cursor and windows stay on the remaining desktop. When the last monitor disappears, the app requests a display wake. It does not hold a continuous sleep assertion or override lid-close sleep.

## Controls

| Action | How |
| --- | --- |
| Toggle external only | Control + Option + Command + E |
| Restore the built-in display | Control + Option + Command + R |
| Temporarily use both screens | Choose **Restore built-in display**. Auto switching pauses until the connected display set changes or the app restarts. |
| Choose monitors | In **OE**, enable automatic switching globally and check individual monitors. Any verified, enabled monitor can trigger the switch. |
| Reset verification | Choose **Forget connected displays**. |
| Start automatically | Move the app to Applications first. Choose **Launch at login** and approve in System Settings if requested. |
| Change language | Choose English or 简体中文 in the controls or menu. |

The app requests global shortcuts. A conflict with another app can prevent registration. The menu reports unavailable shortcuts. The helper watches the original active outputs and tries to restore the built-in panel if the app exits unexpectedly. Changes in a dock or display ID can require verification again.

## Install

The [arm64 ZIP](https://github.com/thomZ1/OnlyExternal/releases/download/v0.1.1/OnlyExternal-0.1.1-arm64.zip) has a local ad-hoc signature and no Apple notarization. Compare its SHA-256 with [SHA256SUMS](https://github.com/thomZ1/OnlyExternal/releases/download/v0.1.1/SHA256SUMS) before extracting. If macOS blocks the preview, review the code and build locally with Xcode Command Line Tools.

```sh
git clone https://github.com/thomZ1/OnlyExternal.git
cd OnlyExternal
./scripts/build.sh
open build/OnlyExternal.app
```

## Recovery and limitations

[Recovery checklist and diagnostics](docs/recovery.md)

- If the screen goes dark, wait through the first-run timeout, then try the restore shortcut or reconnect a working monitor. Choose **Restore and quit**. If necessary, save work on the external display and log out and back in.
- The private API can change or fail. A connected monitor can remain logically online even when powered off. No recovery path is guaranteed. Test locally before relying on a dock.
- Verify only physical displays. Name filters skip common virtual outputs but cannot identify all adapters. Only active outputs count. A passive mirror of the built-in panel must first be switched to extended mode or made the mirror source.
- The app stores display UUID preferences and settings locally. It does not read remote-session logs, upload telemetry, capture the screen or change display brightness.
- See [test results, commands and compatibility notes](docs/testing.md). To uninstall, disable launch at login, choose **Restore and quit**, then remove the app.
