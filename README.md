# OnlyExternal · MacBook 不合盖关闭内屏

**接上外接显示器，让 MacBook 只显示外屏。** OnlyExternal 是一款免费开源的 macOS 菜单栏工具。首次确认显示器后，再次接入时可自动关闭内置屏幕。也可以随时手动切换，保留键盘、触控板和摄像头的使用。

**Use external monitors with your MacBook lid open.** Verify a physical monitor once, then switch to external-only mode automatically or on demand.

[中文使用指南](README.zh-CN.md) · [English setup](#first-use) · [测试记录 / Test results](docs/testing.md) · [反馈问题 / Issues](https://github.com/thomZ1/OnlyExternal/issues)

[下载 / Download for Apple silicon](https://github.com/thomZ1/OnlyExternal/releases/download/v0.1.2/OnlyExternal-0.1.2-arm64.zip) · [SHA-256](https://github.com/thomZ1/OnlyExternal/releases/download/v0.1.2/SHA256SUMS) · [v0.1.2](https://github.com/thomZ1/OnlyExternal/releases/tag/v0.1.2)

有线外屏拔线后自动点亮内屏已在一台 M1 Pro MacBook Pro 上复测通过。虚拟屏支持手动切换。远程软件若在断开后保留虚拟屏，请在结束远程操作前恢复内屏。

**Installation note** · The ZIP is ad-hoc signed and has no Apple notarization. See [Install](#install) and the [recovery checklist](docs/recovery.md).

## MacBook 外接显示器时，怎么只用外屏？

- **扩展桌面**：即使内屏是主显示器，也可以直接切换到“仅第二屏幕”。无需先开启屏幕镜像，鼠标和窗口会留在外屏上。
- **镜像显示**：如果内屏正在镜像外接显示器，可以直接关闭内屏。若镜像方向相反，请先改为扩展模式，或将外屏设为镜像源。
- **在工位和会议室之间切换**：可以让办公桌上的显示器自动关闭内屏，接入会议室投影仪时保留双屏。菜单栏 **OE** 可分别设置每台显示器。

首次使用时，选择 **试用仅外接屏**，在外屏上看到确认窗口后，15 秒内点击 **保持并记住**。想临时用回双屏，选择 **恢复内屏** 或按 `Control + Option + Command + R`。

仅支持 Apple 芯片。编译目标为 macOS 13 及以上。应用使用私有显示接口，不改变合盖休眠规则。

Apple silicon · macOS 13+ build target · Native menu bar app · MIT

## First use

1. Quit any other app managing the built-in display. Save your work. Check that your external monitor or remote virtual display shows a usable desktop. Extended mode works even when the MacBook is the main display. In mirror mode, choose the external monitor as the mirror source.
2. Launch OnlyExternal and choose **Try external only…**. The built-in screen temporarily disconnects. Confirm **Keep & remember** on the external monitor within 15 seconds. If you see nothing, wait for automatic recovery.
3. Subsequent connections to a verified physical monitor can switch automatically. The app tries to restore the panel when the last usable output disappears. Reopen the app from Finder to access the controls if the **OE** menu is hidden.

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

Download the [arm64 ZIP](https://github.com/thomZ1/OnlyExternal/releases/download/v0.1.2/OnlyExternal-0.1.2-arm64.zip) and [SHA256SUMS](https://github.com/thomZ1/OnlyExternal/releases/download/v0.1.2/SHA256SUMS) to the same directory. Run `shasum -a 256 -c SHA256SUMS` there, unzip, then move OnlyExternal.app to Applications. Quit any older instance before opening the new app.

macOS may block a downloaded build without Apple notarization. You can review the source and build the release locally with Xcode Command Line Tools.

```sh
git clone --branch v0.1.2 https://github.com/thomZ1/OnlyExternal.git
cd OnlyExternal
./scripts/build.sh
open build/OnlyExternal.app
```

## Recovery and limitations

[Recovery checklist and diagnostics](docs/recovery.md)

- If the screen goes dark, wait through the first-run timeout, then try the restore shortcut or reconnect a working monitor. Choose **Restore and quit**. If necessary, save work on the external display and log out and back in.
- The private API can change or fail. A connected monitor can remain logically online even when powered off. No recovery path is guaranteed. Test locally before relying on a dock.
- Since 0.1.2, recognized virtual displays support manual switching. Choose **Try turning off…** and confirm on the remote desktop. These displays cannot trigger automatic switching. If the last active output disappears, the app attempts to restore the panel. Some clients keep a virtual output online after disconnection. Restore manually before leaving if needed. Name matching cannot identify every adapter. Only active outputs count. A passive mirror of the built-in panel must first be switched to extended mode or made the mirror source.
- The app stores display UUID preferences and settings locally. It does not read remote-session logs, upload telemetry, capture the screen or change display brightness.
- See [test results, commands and compatibility notes](docs/testing.md). To uninstall, disable launch at login, choose **Restore and quit**, then remove the app.
